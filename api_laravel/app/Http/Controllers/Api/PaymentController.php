<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Payment;
use App\Models\PaymentMethod;
use App\Services\LaundryService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * Pembayaran (FR11) dan verifikasi bukti bayar (FR12).
 */
class PaymentController extends Controller
{
    public function __construct(private LaundryService $svc) {}

    /** GET /payment-methods — metode bayar yang aktif. */
    public function methods()
    {
        return response()->json(PaymentMethod::where('is_active', true)->orderByRaw("FIELD(type,'tunai','transfer','qris')")->get());
    }

    /** GET /payments?status=menunggu — bukti bayar untuk diverifikasi staff. */
    public function index(Request $request)
    {
        $q = Payment::with(['order.customer.user', 'method'])->latest('created_at');
        if ($request->query('status', 'menunggu') === 'menunggu') {
            $q->whereNull('verified_at')->whereNull('note')->whereNotNull('proof_image_url')
                ->whereHas('order', fn ($o) => $o->where('payment_status', 'menunggu verifikasi'));
        }

        return response()->json($q->limit(100)->get()->map(fn ($p) => [
            'payment_id' => $p->payment_id,
            'order_id' => $p->order_id,
            'no_nota' => $p->order->no_nota,
            'customer_name' => $p->order->customer->user->name,
            'total_price' => $p->order->total_price,
            'amount' => $p->amount,
            'method' => $p->method->type,
            'bank_name' => $p->method->bank_name,
            'proof_url' => $p->proof_url,
            'note' => $p->note,
            'created_at' => $p->created_at?->format('Y-m-d H:i'),
        ])->values());
    }

    /**
     * POST /payments
     * - Pelanggan: transfer/QRIS + unggah bukti, status menjadi Menunggu Verifikasi.
     * - Staff: pembayaran tunai, langsung Lunas (A3).
     */
    public function store(Request $request)
    {
        $user = $request->user();
        $data = $request->validate([
            'order_id' => 'required|exists:orders,order_id',
            'method_id' => 'required|exists:payment_methods,method_id',
            'proof' => 'nullable|image|mimes:jpg,jpeg,png|max:'.config('laundry.max_upload_kb'),
        ], ['proof.max' => 'Ukuran bukti bayar maksimal 2 MB.', 'proof.mimes' => 'Bukti bayar harus berformat JPG atau PNG.']);

        $order = Order::with('customer')->findOrFail($data['order_id']);
        $method = PaymentMethod::findOrFail($data['method_id']);

        if ($user->role === 'pelanggan' && $order->customer->user_id !== $user->user_id) {
            abort(404);
        }
        if (in_array($order->order_status, ['menunggu konfirmasi', 'dibatalkan'], true)) {
            return response()->json(['message' => 'Pembayaran bisa dilakukan setelah harga final ditetapkan staff.'], 422);
        }
        if (! in_array($order->payment_status, ['belum bayar', 'ditolak'], true)) {
            return response()->json(['message' => 'Pesanan ini sudah dibayar atau sedang diverifikasi.'], 422);
        }

        if ($method->type === 'tunai') {
            if ($user->role === 'pelanggan') {
                return response()->json(['message' => 'Pembayaran tunai dilakukan langsung ke staff laundry.'], 422);
            }
            DB::transaction(function () use ($order, $method, $user) {
                Payment::create(['order_id' => $order->order_id, 'method_id' => $method->method_id, 'amount' => $order->total_price,
                    'verified_by' => $user->user_id, 'verified_at' => now()]);
                $this->svc->markPaid($order);
            });

            return response()->json(['message' => 'Pembayaran tunai dicatat. Status Lunas.', 'payment_status' => 'lunas']);
        }

        if (! $request->hasFile('proof')) {
            return response()->json(['message' => 'Bukti pembayaran wajib diunggah.', 'errors' => ['proof' => ['Bukti pembayaran wajib diunggah.']]], 422);
        }
        $path = $request->file('proof')->store('bukti-bayar', 'public');

        DB::transaction(function () use ($order, $method, $path) {
            Payment::create(['order_id' => $order->order_id, 'method_id' => $method->method_id,
                'amount' => $order->total_price, 'proof_image_url' => $path]);
            $order->update(['payment_status' => 'menunggu verifikasi']);
            $this->svc->notifyStaff($order->order_id, "Bukti bayar baru untuk pesanan {$order->no_nota}.");
        });

        return response()->json(['message' => 'Bukti bayar terkirim. Menunggu verifikasi staff.', 'payment_status' => 'menunggu verifikasi'], 201);
    }

    /** PUT /payments/{id}/verify — terima bukti bayar, status Lunas + tambah poin. */
    public function verify(Request $request, string $id)
    {
        $payment = $this->pending($id);
        $points = DB::transaction(function () use ($payment, $request) {
            $payment->update(['verified_by' => $request->user()->user_id, 'verified_at' => now()]);

            return $this->svc->markPaid($payment->order);
        });

        return response()->json(['message' => "Pembayaran diterima. Pelanggan mendapat {$points} poin.", 'payment_status' => 'lunas']);
    }

    /** PUT /payments/{id}/reject — tolak bukti bayar, pelanggan bisa unggah ulang (A5). */
    public function reject(Request $request, string $id)
    {
        $data = $request->validate(['note' => 'required|string|max:255'], ['note.required' => 'Alasan penolakan wajib diisi.']);
        $payment = $this->pending($id);
        DB::transaction(function () use ($payment, $data, $request) {
            $payment->update(['note' => $data['note'], 'verified_by' => $request->user()->user_id]);
            $payment->order->update(['payment_status' => 'ditolak']);
            $this->svc->notify($payment->order->customer->user_id, $payment->order_id,
                "Bukti bayar pesanan {$payment->order->no_nota} ditolak: {$data['note']}. Silakan unggah ulang.");
        });

        return response()->json(['message' => 'Bukti bayar ditolak.', 'payment_status' => 'ditolak']);
    }

    private function pending(string $id): Payment
    {
        $payment = Payment::with('order.customer')->findOrFail($id);
        if ($payment->verified_at || $payment->note || $payment->order->payment_status !== 'menunggu verifikasi') {
            abort(response()->json(['message' => 'Bukti bayar ini sudah diproses.'], 422));
        }

        return $payment;
    }
}
