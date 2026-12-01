<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Concerns\PresentsOrder;
use App\Http\Controllers\Controller;
use App\Models\Customer;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Payment;
use App\Models\PaymentMethod;
use App\Models\PointTransaction;
use App\Services\LaundryService;
use Barryvdh\DomPDF\Facade\Pdf;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Pemesanan online, order konter, proses pesanan, lacak status, riwayat, nota, dan pembatalan.
 */
class OrderController extends Controller
{
    use PresentsOrder;

    public function __construct(private LaundryService $svc) {}

    /** POST /orders/estimate — harga estimasi dari perkiraan berat (B6). */
    public function estimate(Request $request)
    {
        $data = $this->validateItems($request);
        $customer = $request->user()->customer;
        $promo = $this->svc->findValidPromo($data['promo_code'] ?? null);
        $pointValue = $customer ? $this->svc->unusedRedemptionValue($customer) : 0;
        $p = $this->svc->price($data['items'], (bool) ($data['pickup'] ?? false), $promo, $pointValue);

        return response()->json([
            'items' => collect($p['lines'])->map(fn ($l) => [
                'service_id' => $l['service']->service_id, 'service_name' => $l['service']->service_name,
                'unit' => $l['service']->unit, 'price_per_unit' => $l['service']->price_per_unit,
                'quantity' => $l['quantity'], 'subtotal' => $l['subtotal'],
            ]),
            'subtotal' => $p['subtotal'], 'promo_discount' => $p['promo_discount'], 'point_discount' => $p['point_discount'],
            'delivery_fee' => $p['delivery_fee'], 'total' => $p['total'],
            'pickup_slots' => config('laundry.pickup_slots'),
        ]);
    }

    /** POST /orders — pesanan online (pelanggan) atau order konter (staff). */
    public function store(Request $request)
    {
        $user = $request->user();

        return $user->role === 'pelanggan' ? $this->storeOnline($request) : $this->storeCounter($request);
    }

    private function storeOnline(Request $request)
    {
        $data = $this->validateItems($request) + $request->validate([
            'pickup_address' => 'required_if:pickup,true|nullable|string',
            'pickup_date' => 'required_if:pickup,true|nullable|date|after_or_equal:today',
            'pickup_slot' => 'required_if:pickup,true|nullable|string',
        ]);
        $customer = $request->user()->customer;
        $pickup = (bool) ($data['pickup'] ?? false);
        $promo = $this->svc->findValidPromo($data['promo_code'] ?? null);

        $order = DB::transaction(function () use ($data, $customer, $pickup, $promo, $request) {
            $p = $this->svc->price($data['items'], $pickup, $promo, $this->svc->unusedRedemptionValue($customer));
            $schedule = null;
            if ($pickup) {
                $start = explode('-', $data['pickup_slot'])[0];
                $schedule = Carbon::parse($data['pickup_date'].' '.str_replace('.', ':', $start));
            }
            $order = Order::create([
                'no_nota' => $this->svc->nextNota(),
                'customer_id' => $customer->customer_id,
                'promo_id' => $promo?->promo_id,
                'order_type' => 'online',
                'estimated_weight' => collect($p['lines'])->where('service.unit', 'kg')->sum('quantity') ?: null,
                'pickup_address' => $pickup ? $data['pickup_address'] : null,
                'pickup_schedule' => $schedule,
                'delivery_fee' => $p['delivery_fee'],
                'order_status' => 'menunggu konfirmasi',
                'payment_status' => 'belum bayar',
            ]);
            $this->saveItems($order, $p['lines']);
            $used = $this->svc->attachRedemptions($customer, $order);
            $order->update([
                'points_redeemed' => $used['points'],
                'discount' => $p['promo_discount'] + $p['point_discount'],
                'total_price' => $p['total'],
            ]);
            $this->svc->logStatus($order, 'menunggu konfirmasi', $request->user());
            $this->svc->notifyStaff($order->order_id, "Pesanan baru {$order->no_nota} dari {$request->user()->name} menunggu konfirmasi.");

            return $order;
        });

        return response()->json($this->presentOrder($order->fresh($this->orderRelations())), 201);
    }

    private function storeCounter(Request $request)
    {
        $data = $this->validateItems($request) + $request->validate([
            'customer_id' => 'required|exists:customers,customer_id',
            'pay_now' => 'sometimes|boolean',
        ]);
        $customer = Customer::with('user')->findOrFail($data['customer_id']);
        $promo = $this->svc->findValidPromo($data['promo_code'] ?? null);
        $staff = $request->user();

        $order = DB::transaction(function () use ($data, $customer, $promo, $staff) {
            $p = $this->svc->price($data['items'], false, $promo, $this->svc->unusedRedemptionValue($customer));
            $order = Order::create([
                'no_nota' => $this->svc->nextNota(),
                'customer_id' => $customer->customer_id,
                'handled_by' => $staff->user_id,
                'promo_id' => $promo?->promo_id,
                'order_type' => 'konter',
                'total_actual_weight' => collect($p['lines'])->where('service.unit', 'kg')->sum('quantity') ?: null,
                'order_status' => 'diterima',
                'payment_status' => 'belum bayar',
            ]);
            $this->saveItems($order, $p['lines']);
            $used = $this->svc->attachRedemptions($customer, $order);
            $order->update([
                'points_redeemed' => $used['points'],
                'discount' => $p['promo_discount'] + $p['point_discount'],
                'total_price' => $p['total'],
            ]);
            $this->svc->logStatus($order, 'diterima', $staff);
            $this->svc->notify($customer->user_id, $order->order_id, "Order {$order->no_nota} diterima. Total Rp".number_format($p['total'], 0, ',', '.').'.');

            if (! empty($data['pay_now'])) {
                $cash = PaymentMethod::where('type', 'tunai')->firstOrFail();
                Payment::create(['order_id' => $order->order_id, 'method_id' => $cash->method_id, 'amount' => $p['total'],
                    'verified_by' => $staff->user_id, 'verified_at' => now()]);
                $this->svc->markPaid($order->fresh('customer'));
            }

            return $order;
        });

        return response()->json($this->presentOrder($order->fresh($this->orderRelations())), 201);
    }

    /** GET /orders?status= — Proses Pesanan untuk staff (beserta jumlah per status). */
    public function index(Request $request)
    {
        $q = Order::with($this->orderRelations())->latest('created_at');
        $status = $request->query('status');
        if ($status === 'aktif' || ! $status) {
            $q->whereNotIn('order_status', ['selesai', 'dibatalkan']);
        } elseif ($status !== 'semua') {
            $q->where('order_status', $status);
        }
        if ($search = $request->query('search')) {
            $q->where(fn ($w) => $w->where('no_nota', 'like', "%{$search}%")
                ->orWhereHas('customer.user', fn ($u) => $u->where('name', 'like', "%{$search}%")));
        }

        $counts = Order::select('order_status', DB::raw('count(*) as n'))->groupBy('order_status')->pluck('n', 'order_status');

        return response()->json([
            'summary' => [
                'menunggu_konfirmasi' => (int) ($counts['menunggu konfirmasi'] ?? 0),
                'diproses' => (int) (($counts['diterima'] ?? 0) + ($counts['dicuci'] ?? 0) + ($counts['disetrika'] ?? 0)),
                'siap' => (int) (($counts['siap diambil'] ?? 0) + ($counts['siap diantar'] ?? 0)),
                'menunggu_verifikasi' => Order::where('payment_status', 'menunggu verifikasi')->count(),
            ],
            'data' => $q->limit(100)->get()->map(fn ($o) => $this->presentOrder($o, false))->values(),
        ]);
    }

    /** GET /orders/history — riwayat pesanan pelanggan. */
    public function history(Request $request)
    {
        $customer = $request->user()->customer;
        $q = Order::with($this->orderRelations())->where('customer_id', $customer->customer_id)->latest('created_at');
        if ($request->query('tab') === 'aktif') {
            $q->whereNotIn('order_status', ['selesai', 'dibatalkan']);
        } elseif ($request->query('tab') === 'riwayat') {
            $q->whereIn('order_status', ['selesai', 'dibatalkan']);
        }

        return response()->json($q->get()->map(fn ($o) => $this->presentOrder($o, false))->values());
    }

    /** GET /orders/{id} — detail dan riwayat status. */
    public function show(Request $request, string $id)
    {
        return response()->json($this->presentOrder($this->findAccessible($request, $id)));
    }

    /** GET /orders/{id}/receipt — nota digital PDF (D14). */
    public function receipt(Request $request, string $id)
    {
        $order = $this->findAccessible($request, $id);
        $pdf = Pdf::loadView('pdf.nota', ['o' => $this->presentOrder($order)])->setPaper([0, 0, 226.77, 600]);

        return $pdf->download("Nota-{$order->no_nota}.pdf");
    }

    /** PUT /orders/{id}/cancel — pembatalan oleh pelanggan sebelum Dicuci (FR17). */
    public function cancel(Request $request, string $id)
    {
        $order = $this->findAccessible($request, $id);
        if ($request->user()->role !== 'pelanggan') {
            abort(403, 'Pembatalan hanya dapat dilakukan oleh pelanggan.');
        }
        if (! in_array($order->order_status, ['menunggu konfirmasi', 'diterima'], true)) {
            return response()->json(['message' => 'Pesanan tidak bisa dibatalkan karena cucian sudah diproses.'], 422);
        }
        if ($order->payment_status === 'lunas' || $order->payment_status === 'menunggu verifikasi') {
            return response()->json(['message' => 'Pesanan yang sudah dibayar tidak bisa dibatalkan. Hubungi staff laundry.'], 422);
        }

        DB::transaction(function () use ($order, $request) {
            // Potongan poin yang dipakai dikembalikan agar bisa dipakai di pesanan berikutnya
            PointTransaction::where('order_id', $order->order_id)->where('type', 'tukar')->update(['order_id' => null]);
            $order->update(['order_status' => 'dibatalkan', 'points_redeemed' => 0]);
            $this->svc->logStatus($order, 'dibatalkan', $request->user());
            $this->svc->notifyStaff($order->order_id, "Pesanan {$order->no_nota} dibatalkan oleh pelanggan.");
        });

        return response()->json($this->presentOrder($order->fresh($this->orderRelations())));
    }

    /** PUT /orders/{id}/confirm — konfirmasi pesanan online + berat hasil timbang (FR08). */
    public function confirm(Request $request, string $id)
    {
        $order = Order::with('items.service', 'customer', 'promo')->findOrFail($id);
        if ($order->order_status !== 'menunggu konfirmasi') {
            return response()->json(['message' => 'Pesanan ini sudah dikonfirmasi atau dibatalkan.'], 422);
        }
        $data = $request->validate([
            'items' => 'required|array|min:1',
            'items.*.item_id' => 'required|string',
            'items.*.quantity' => 'required|numeric|gt:0',
        ]);

        DB::transaction(function () use ($order, $data, $request) {
            $qty = collect($data['items'])->pluck('quantity', 'item_id');
            $lines = $order->items->map(fn ($i) => ['service_id' => $i->service_id, 'quantity' => (float) ($qty[$i->item_id] ?? $i->quantity_or_weight)])->all();
            $pointValue = PointTransaction::with('reward')->where('order_id', $order->order_id)->where('type', 'tukar')->get()->sum(fn ($t) => $t->reward?->discount_value ?? 0);
            // Promo yang sudah dipakai saat memesan tetap berlaku walaupun masa berlakunya lewat saat ditimbang
            $p = $this->svc->price($lines, $order->isPickup(), $order->promo, $pointValue);
            foreach ($order->items as $i => $item) {
                $item->update(['quantity_or_weight' => $p['lines'][$i]['quantity'], 'subtotal' => $p['lines'][$i]['subtotal']]);
            }
            $order->update([
                'total_actual_weight' => collect($p['lines'])->where('service.unit', 'kg')->sum('quantity') ?: null,
                'discount' => $p['promo_discount'] + $p['point_discount'],
                'delivery_fee' => $p['delivery_fee'],
                'total_price' => $p['total'],
                'handled_by' => $request->user()->user_id,
                'order_status' => 'diterima',
            ]);
            $this->svc->logStatus($order, 'diterima', $request->user());
            $this->svc->notify($order->customer->user_id, $order->order_id,
                "Pesanan {$order->no_nota} dikonfirmasi. Harga final Rp".number_format($p['total'], 0, ',', '.').'.');
        });

        return response()->json($this->presentOrder($order->fresh($this->orderRelations())));
    }

    /** PUT /orders/{id}/status — perbarui status ke tahap berikutnya (FR09). */
    public function updateStatus(Request $request, string $id)
    {
        $order = Order::with('customer')->findOrFail($id);
        $data = $request->validate(['status' => 'required|string']);
        $next = $order->nextStatus();
        if (! $next || $data['status'] !== $next) {
            return response()->json(['message' => 'Status tidak sesuai urutan proses.'], 422);
        }
        if ($next === 'selesai' && $order->payment_status !== 'lunas') {
            return response()->json(['message' => 'Pesanan hanya bisa diselesaikan jika sudah lunas.'], 422);
        }

        DB::transaction(function () use ($order, $next, $request) {
            $order->update(['order_status' => $next, 'handled_by' => $order->handled_by ?? $request->user()->user_id]);
            $this->svc->logStatus($order, $next, $request->user());
            $this->svc->notify($order->customer->user_id, $order->order_id, "Status pesanan {$order->no_nota}: ".ucwords($next).'.');
        });

        return response()->json($this->presentOrder($order->fresh($this->orderRelations())));
    }

    // ---------------------------------------------------------------
    private function validateItems(Request $request): array
    {
        return $request->validate([
            'items' => 'required|array|min:1',
            'items.*.service_id' => 'required|string',
            'items.*.quantity' => 'required|numeric|gt:0',
            'pickup' => 'sometimes|boolean',
            'promo_code' => 'nullable|string|max:50',
        ], ['items.*.quantity.gt' => 'Berat/jumlah harus lebih dari 0.']);
    }

    private function saveItems(Order $order, array $lines): void
    {
        foreach ($lines as $l) {
            OrderItem::create([
                'order_id' => $order->order_id, 'service_id' => $l['service']->service_id,
                'quantity_or_weight' => $l['quantity'], 'subtotal' => $l['subtotal'],
            ]);
        }
    }

    private function findAccessible(Request $request, string $id): Order
    {
        $order = Order::with($this->orderRelations())->findOrFail($id);
        $user = $request->user();
        if ($user->role === 'pelanggan' && $order->customer->user_id !== $user->user_id) {
            abort(404);
        }

        return $order;
    }
}
