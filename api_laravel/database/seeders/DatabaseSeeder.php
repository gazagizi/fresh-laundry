<?php

namespace Database\Seeders;

use App\Models\Customer;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\OrderStatusLog;
use App\Models\Payment;
use App\Models\PaymentMethod;
use App\Models\PointReward;
use App\Models\PointTransaction;
use App\Models\Promo;
use App\Models\Rating;
use App\Models\Service;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Hash;

/**
 * Data contoh Fresh Laundry (D15). Semua akun contoh memakai password: password
 */
class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $pass = Hash::make('password');

        $owner = User::create(['name' => 'Pemilik Fresh Laundry', 'email' => 'pemilik@freshlaundry.test', 'phone' => '081200000001', 'password_hash' => $pass, 'role' => 'pemilik']);
        $andi = User::create(['name' => 'Andi Pratama', 'email' => 'andi@freshlaundry.test', 'phone' => '081200000002', 'password_hash' => $pass, 'role' => 'staff']);
        User::create(['name' => 'Maya Sari', 'email' => 'maya@freshlaundry.test', 'phone' => '081200000003', 'password_hash' => $pass, 'role' => 'staff']);

        $customers = [];
        foreach ([
            ['Rina Wulandari', 'rina@contoh.test', '081300000001', 'Jl. Contoh No. 12, Semarang'],
            ['Sari Dewi', null, '081300000002', 'Jl. Melati No. 3, Semarang'],
            ['Budi Santoso', 'budi@contoh.test', '081300000003', 'Jl. Mawar No. 8, Semarang'],
        ] as [$name, $email, $phone, $addr]) {
            $u = User::create(['name' => $name, 'email' => $email, 'phone' => $phone, 'password_hash' => $pass, 'role' => 'pelanggan']);
            $customers[] = Customer::create(['user_id' => $u->user_id, 'address' => $addr, 'points' => 0]);
        }

        $svc = [];
        foreach ([
            ['Cuci Setrika', 'kiloan', 'kg', 7000], ['Cuci Saja', 'kiloan', 'kg', 5000], ['Setrika Saja', 'kiloan', 'kg', 4000],
            ['Selimut', 'satuan', 'pcs', 15000], ['Bed Cover', 'satuan', 'pcs', 25000], ['Jaket', 'satuan', 'pcs', 10000],
        ] as [$n, $c, $u, $p]) {
            $svc[$n] = Service::create(['service_name' => $n, 'category' => $c, 'unit' => $u, 'price_per_unit' => $p]);
        }

        $tunai = PaymentMethod::create(['type' => 'tunai', 'account_holder' => 'Fresh Laundry']);
        PaymentMethod::create(['type' => 'transfer', 'bank_name' => 'BRI', 'account_number' => '0123-01-000123-50-1', 'account_holder' => 'Fresh Laundry']);
        $bca = PaymentMethod::create(['type' => 'transfer', 'bank_name' => 'BCA', 'account_number' => '1234567890', 'account_holder' => 'Fresh Laundry']);
        $qris = PaymentMethod::create(['type' => 'qris', 'account_holder' => 'Fresh Laundry']);

        foreach ([['Potongan Rp5.000', 50, 5000], ['Potongan Rp10.000', 100, 10000], ['Potongan Rp25.000', 250, 25000]] as [$n, $p, $v]) {
            PointReward::create(['reward_name' => $n, 'points_required' => $p, 'discount_value' => $v]);
        }

        Promo::create(['promo_code' => 'HEMAT10', 'discount_percentage' => 10, 'valid_until' => '2026-12-31']);
        Promo::create(['promo_code' => 'DESEMBER15', 'discount_percentage' => 15, 'valid_until' => '2026-12-31']);

        // Riwayat transaksi 30 hari terakhir untuk laporan pendapatan
        $methods = [$tunai, $bca, $qris];
        $names = array_keys($svc);
        mt_srand(7);
        $seq = [];
        for ($d = 30; $d >= 1; $d--) {
            $day = Carbon::today()->subDays($d)->setTime(9, 0);
            for ($k = 0, $n = mt_rand(3, 5); $k < $n; $k++) {
                $s = $svc[$names[mt_rand(0, 5)]];
                $qty = $s->unit === 'kg' ? mt_rand(20, 70) / 10 : mt_rand(1, 3);
                $sub = $qty * $s->price_per_unit;
                // Rina pelanggan paling sering (untuk contoh poin member)
                $cust = $customers[mt_rand(0, 9) < 5 ? 0 : mt_rand(1, 2)];
                $online = mt_rand(0, 1) === 1;
                $fee = $online ? 5000 : 0;
                $key = $day->format('ymd');
                $seq[$key] = ($seq[$key] ?? 0) + 1;
                $at = $day->copy()->addMinutes($k * 75);
                $done = fn (int $h) => $at->copy()->addHours($h)->min(now());
                $o = Order::create([
                    'no_nota' => 'FL-'.$key.'-'.str_pad((string) $seq[$key], 3, '0', STR_PAD_LEFT),
                    'customer_id' => $cust->customer_id, 'handled_by' => $andi->user_id,
                    'order_type' => $online ? 'online' : 'konter',
                    'estimated_weight' => $online && $s->unit === 'kg' ? round($qty) : null,
                    'total_actual_weight' => $s->unit === 'kg' ? $qty : null,
                    'pickup_address' => $online ? $cust->address : null,
                    'pickup_schedule' => $online ? $at : null,
                    'delivery_fee' => $fee, 'total_price' => $sub + $fee,
                    'order_status' => 'selesai', 'payment_status' => 'lunas', 'created_at' => $at,
                ]);
                OrderItem::create(['order_id' => $o->order_id, 'service_id' => $s->service_id, 'quantity_or_weight' => $qty, 'subtotal' => $sub]);
                // Alur status sesuai jenis pesanan (online: konfirmasi dulu, lalu diantar kembali)
                $steps = $online
                    ? ['menunggu konfirmasi', 'diterima', 'dicuci', 'disetrika', 'siap diantar', 'selesai']
                    : ['diterima', 'dicuci', 'disetrika', 'siap diambil', 'selesai'];
                foreach ($steps as $i => $st) {
                    OrderStatusLog::create(['order_id' => $o->order_id, 'status' => $st,
                        'changed_by' => $st === 'menunggu konfirmasi' ? $cust->user_id : $andi->user_id, 'timestamp' => $done($i * 5)]);
                }
                $m = $methods[mt_rand(0, 2)];
                Payment::create(['order_id' => $o->order_id, 'method_id' => $m->method_id, 'amount' => $o->total_price,
                    'verified_by' => $andi->user_id, 'verified_at' => $done(20), 'created_at' => $done(19)]);
                $pts = (int) floor($o->total_price / 10000);
                PointTransaction::create(['customer_id' => $cust->customer_id, 'order_id' => $o->order_id, 'type' => 'dapat', 'points' => $pts, 'created_at' => $done(20)]);
                $cust->increment('points', $pts);
                if (mt_rand(0, 2) > 0) {
                    Rating::create(['order_id' => $o->order_id, 'customer_id' => $cust->customer_id, 'score' => mt_rand(4, 5), 'review_text' => 'Bersih dan wangi.']);
                }
            }
        }

        // Pesanan yang masih berjalan hari ini (untuk demo Proses Pesanan)
        $rina = $customers[0];
        $today = Carbon::today()->format('ymd');
        $mk = function (int $n, array $attr, array $logs) use ($today, $andi) {
            $o = Order::create($attr + ['no_nota' => "FL-{$today}-".str_pad((string) $n, 3, '0', STR_PAD_LEFT), 'created_at' => now()->subHours(5 - $n)]);
            foreach ($logs as $st) {
                OrderStatusLog::create(['order_id' => $o->order_id, 'status' => $st, 'changed_by' => $st === 'menunggu konfirmasi' ? null : $andi->user_id]);
            }

            return $o;
        };
        $o1 = $mk(1, ['customer_id' => $rina->customer_id, 'order_type' => 'online', 'estimated_weight' => 3, 'pickup_address' => $rina->address,
            'pickup_schedule' => Carbon::today()->setTime(13, 0), 'delivery_fee' => 5000, 'total_price' => 20000, 'order_status' => 'menunggu konfirmasi'], ['menunggu konfirmasi']);
        OrderItem::create(['order_id' => $o1->order_id, 'service_id' => $svc['Cuci Saja']->service_id, 'quantity_or_weight' => 3, 'subtotal' => 15000]);

        $o2 = $mk(2, ['customer_id' => $rina->customer_id, 'handled_by' => $andi->user_id, 'order_type' => 'online', 'estimated_weight' => 4, 'total_actual_weight' => 4.5,
            'pickup_address' => $rina->address, 'pickup_schedule' => Carbon::today()->setTime(8, 0), 'delivery_fee' => 5000, 'total_price' => 36500, 'order_status' => 'dicuci'],
            ['menunggu konfirmasi', 'diterima', 'dicuci']);
        OrderItem::create(['order_id' => $o2->order_id, 'service_id' => $svc['Cuci Setrika']->service_id, 'quantity_or_weight' => 4.5, 'subtotal' => 31500]);

        $o3 = $mk(3, ['customer_id' => $customers[1]->customer_id, 'handled_by' => $andi->user_id, 'order_type' => 'konter', 'total_actual_weight' => 3,
            'total_price' => 15000, 'order_status' => 'diterima'], ['diterima']);
        OrderItem::create(['order_id' => $o3->order_id, 'service_id' => $svc['Cuci Saja']->service_id, 'quantity_or_weight' => 3, 'subtotal' => 15000]);
    }
}
