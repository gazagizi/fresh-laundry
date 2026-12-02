<?php

namespace App\Services;

use App\Models\Customer;
use App\Models\Notification;
use App\Models\Order;
use App\Models\OrderStatusLog;
use App\Models\PointTransaction;
use App\Models\Promo;
use App\Models\Service;
use App\Models\User;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Aturan bisnis yang dipakai bersama oleh beberapa controller.
 */
class LaundryService
{
    /** Nomor nota FL-YYMMDD-NNN, berurutan per hari (AB01). */
    public function nextNota(?Carbon $date = null): string
    {
        $date ??= now();
        $prefix = 'FL-'.$date->format('ymd').'-';
        $last = Order::where('no_nota', 'like', $prefix.'%')->lockForUpdate()->max('no_nota');
        $n = $last ? ((int) substr($last, -3)) + 1 : 1;

        return $prefix.str_pad((string) $n, 3, '0', STR_PAD_LEFT);
    }

    /**
     * Hitung rincian harga (AB02).
     *
     * @param  array<int, array{service_id: string, quantity: float}>  $items
     */
    public function price(array $items, bool $pickup, ?Promo $promo, float $pointDiscount = 0): array
    {
        $lines = [];
        $subtotal = 0;
        foreach ($items as $it) {
            $service = Service::where('service_id', $it['service_id'])->where('is_active', true)->first();
            if (! $service) {
                throw ValidationException::withMessages(['items' => 'Layanan tidak ditemukan atau tidak aktif.']);
            }
            $qty = (float) $it['quantity'];
            $line = round($qty * $service->price_per_unit, 2);
            $subtotal += $line;
            $lines[] = ['service' => $service, 'quantity' => $qty, 'subtotal' => $line];
        }

        $promoDiscount = $promo ? round($subtotal * $promo->discount_percentage / 100, 2) : 0;
        $deliveryFee = $pickup ? (float) config('laundry.delivery_fee') : 0;
        $pointDiscount = min($pointDiscount, max(0, $subtotal - $promoDiscount));
        $total = max(0, $subtotal - $promoDiscount - $pointDiscount + $deliveryFee);

        return [
            'lines' => $lines,
            'subtotal' => $subtotal,
            'promo_discount' => $promoDiscount,
            'point_discount' => $pointDiscount,
            'delivery_fee' => $deliveryFee,
            'total' => $total,
        ];
    }

    public function findValidPromo(?string $code): ?Promo
    {
        if (! $code) {
            return null;
        }
        $promo = Promo::where('promo_code', strtoupper(trim($code)))->first();
        if (! $promo || ! $promo->isValid()) {
            throw ValidationException::withMessages(['promo_code' => 'Kode promo tidak valid atau sudah berakhir.']);
        }

        return $promo;
    }

    /**
     * Penukaran poin yang belum terpakai (type tukar, order_id kosong) milik pelanggan (AB09).
     */
    public function unusedRedemptions(Customer $customer)
    {
        return PointTransaction::with('reward')
            ->where('customer_id', $customer->customer_id)
            ->where('type', 'tukar')
            ->whereNull('order_id')
            ->get();
    }

    public function unusedRedemptionValue(Customer $customer): float
    {
        return (float) $this->unusedRedemptions($customer)->sum(fn ($t) => $t->reward?->discount_value ?? 0);
    }

    /** Pasang penukaran yang belum terpakai ke pesanan baru. */
    public function attachRedemptions(Customer $customer, Order $order): array
    {
        $rows = $this->unusedRedemptions($customer);
        $value = 0;
        $points = 0;
        foreach ($rows as $row) {
            $row->update(['order_id' => $order->order_id]);
            $value += $row->reward?->discount_value ?? 0;
            $points += abs($row->points);
        }

        return ['value' => $value, 'points' => $points];
    }

    public function logStatus(Order $order, string $status, ?User $by): void
    {
        OrderStatusLog::create([
            'order_id' => $order->order_id,
            'status' => $status,
            'changed_by' => $by?->user_id,
            'timestamp' => now(),
        ]);
    }

    public function notify(?string $userId, ?string $orderId, string $message): void
    {
        if ($userId) {
            Notification::create(['user_id' => $userId, 'order_id' => $orderId, 'message' => $message]);
            $this->push([$userId], $orderId, $message);
        }
    }

    /** Push FCM dikirim setelah respons API selesai, jadi tidak memperlambat aplikasi. */
    private function push(array $userIds, ?string $orderId, string $message): void
    {
        defer(fn () => app(FcmService::class)->sendToUsers($userIds, $message, $orderId));
    }

    /** Kirim notifikasi ke semua staff dan pemilik yang aktif. */
    public function notifyStaff(?string $orderId, string $message): void
    {
        User::whereIn('role', ['staff', 'pemilik'])->where('is_active', true)->pluck('user_id')
            ->each(fn ($id) => Notification::create(['user_id' => $id, 'order_id' => $orderId, 'message' => $message]))
            ->pipe(fn ($ids) => $this->push($ids->all(), $orderId, $message));
    }

    /** Tandai lunas lalu tambahkan poin (AB06, AB09). */
    public function markPaid(Order $order): int
    {
        return DB::transaction(function () use ($order) {
            $order->update(['payment_status' => 'lunas']);
            $points = (int) floor($order->total_price / max(1, (int) config('laundry.rupiah_per_point')));
            if ($points > 0) {
                PointTransaction::create([
                    'customer_id' => $order->customer_id, 'order_id' => $order->order_id,
                    'type' => 'dapat', 'points' => $points,
                ]);
                $order->customer()->increment('points', $points);
            }
            $this->notify($order->customer->user_id, $order->order_id,
                "Pembayaran pesanan {$order->no_nota} sudah lunas. Kamu mendapat {$points} poin.");

            return $points;
        });
    }

    public static function statusLabel(string $status): string
    {
        return ucwords($status);
    }
}
