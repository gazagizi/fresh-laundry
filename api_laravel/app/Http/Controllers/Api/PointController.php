<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PointReward;
use App\Models\PointTransaction;
use App\Services\LaundryService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * Poin member dan penukaran lewat katalog (FR15, AB09).
 */
class PointController extends Controller
{
    public function __construct(private LaundryService $svc) {}

    /** GET /points — saldo, katalog, potongan tersimpan, dan riwayat. */
    public function index(Request $request)
    {
        $customer = $request->user()->customer;
        $unused = $this->svc->unusedRedemptions($customer);

        return response()->json([
            'balance' => $customer->points,
            'rupiah_per_point' => (int) config('laundry.rupiah_per_point'),
            'saved_discount' => (float) $unused->sum(fn ($t) => $t->reward?->discount_value ?? 0),
            'catalog' => PointReward::where('is_active', true)->orderBy('points_required')->get(),
            'history' => PointTransaction::with(['reward', 'order'])->where('customer_id', $customer->customer_id)
                ->latest('created_at')->limit(50)->get()->map(fn ($t) => [
                    'transaction_id' => $t->transaction_id,
                    'type' => $t->type,
                    'points' => $t->points,
                    'reward_name' => $t->reward?->reward_name,
                    'no_nota' => $t->order?->no_nota,
                    'used' => $t->type === 'tukar' ? $t->order_id !== null : null,
                    'created_at' => $t->created_at?->format('Y-m-d H:i'),
                ])->values(),
        ]);
    }

    /** POST /points/redeem — tukar poin; potongan dipakai otomatis di pesanan berikutnya. */
    public function redeem(Request $request)
    {
        $data = $request->validate(['reward_id' => 'required|exists:point_rewards,reward_id']);
        $customer = $request->user()->customer;
        $reward = PointReward::where('is_active', true)->findOrFail($data['reward_id']);

        if ($customer->points < $reward->points_required) {
            return response()->json(['message' => 'Poin kamu belum cukup untuk penukaran ini.'], 422);
        }

        DB::transaction(function () use ($customer, $reward) {
            $customer->decrement('points', $reward->points_required);
            PointTransaction::create([
                'customer_id' => $customer->customer_id, 'reward_id' => $reward->reward_id,
                'order_id' => null, 'type' => 'tukar', 'points' => $reward->points_required,
            ]);
        });

        return response()->json([
            'message' => "Berhasil menukar {$reward->reward_name}. Potongan akan dipakai otomatis di pesanan berikutnya.",
            'balance' => $customer->fresh()->points,
        ]);
    }
}
