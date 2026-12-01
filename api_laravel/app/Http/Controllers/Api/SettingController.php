<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PaymentMethod;
use App\Models\PointReward;
use App\Models\Promo;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

/**
 * Menu Pengaturan pemilik: promo (FR20), katalog poin (FR15), metode pembayaran (FR13).
 */
class SettingController extends Controller
{
    /** GET /settings */
    public function index()
    {
        return response()->json([
            'promos' => Promo::orderByDesc('valid_until')->get()->map(fn ($p) => $this->promo($p)),
            'rewards' => PointReward::orderBy('points_required')->get(),
            'payment_methods' => PaymentMethod::orderByRaw("FIELD(type,'tunai','transfer','qris')")->get(),
            'config' => [
                'delivery_fee' => (int) config('laundry.delivery_fee'),
                'rupiah_per_point' => (int) config('laundry.rupiah_per_point'),
            ],
        ]);
    }

    /** GET /promos — promo aktif untuk banner beranda pelanggan. */
    public function activePromos()
    {
        return response()->json(Promo::whereDate('valid_until', '>=', today())->orderBy('valid_until')->get()->map(fn ($p) => $this->promo($p)));
    }

    /** POST /settings/{jenis} dan POST /settings/{jenis}/{id} (multipart untuk gambar). */
    public function save(Request $request, string $jenis, ?string $id = null)
    {
        return match ($jenis) {
            'promo' => $this->savePromo($request, $id),
            'reward' => $this->saveReward($request, $id),
            'payment-method' => $this->saveMethod($request, $id),
            default => abort(404),
        };
    }

    /** DELETE /settings/promo/{id} */
    public function destroyPromo(string $id)
    {
        $promo = Promo::findOrFail($id);
        if ($promo->banner_image) {
            Storage::disk('public')->delete($promo->banner_image);
        }
        $promo->delete();

        return response()->json(['message' => 'Promo dihapus.']);
    }

    private function savePromo(Request $request, ?string $id)
    {
        $promo = $id ? Promo::findOrFail($id) : new Promo;
        $data = $request->validate([
            'promo_code' => 'required|string|max:50|unique:promos,promo_code,'.($id ?? 'NULL').',promo_id',
            'discount_percentage' => 'required|numeric|min:1|max:100',
            'valid_until' => 'required|date',
            'banner' => 'nullable|image|mimes:jpg,jpeg,png|max:'.config('laundry.max_upload_kb'),
        ]);
        $data['promo_code'] = strtoupper($data['promo_code']);
        if ($request->hasFile('banner')) {
            $data['banner_image'] = $request->file('banner')->store('banner-promo', 'public');
        }
        unset($data['banner']);
        $promo->fill($data)->save();

        return response()->json($this->promo($promo), $id ? 200 : 201);
    }

    private function saveReward(Request $request, ?string $id)
    {
        $reward = $id ? PointReward::findOrFail($id) : new PointReward;
        $data = $request->validate([
            'reward_name' => 'required|string|max:100',
            'points_required' => 'required|integer|min:1',
            'discount_value' => 'required|numeric|min:0',
            'is_active' => 'sometimes|boolean',
        ]);
        $reward->fill($data)->save();

        return response()->json($reward, $id ? 200 : 201);
    }

    private function saveMethod(Request $request, ?string $id)
    {
        $method = $id ? PaymentMethod::findOrFail($id) : new PaymentMethod;
        $data = $request->validate([
            'type' => 'required|in:tunai,transfer,qris',
            'bank_name' => 'required_if:type,transfer|nullable|string|max:50',
            'account_number' => 'required_if:type,transfer|nullable|string|max:30',
            'account_holder' => 'nullable|string|max:100',
            'is_active' => 'sometimes|boolean',
            'qris' => 'nullable|image|mimes:jpg,jpeg,png|max:'.config('laundry.max_upload_kb'),
        ]);
        if ($request->hasFile('qris')) {
            $data['qris_image'] = $request->file('qris')->store('qris', 'public');
        }
        unset($data['qris']);
        $method->fill($data)->save();

        return response()->json($method->fresh(), $id ? 200 : 201);
    }

    private function promo(Promo $p): array
    {
        return [
            'promo_id' => $p->promo_id, 'promo_code' => $p->promo_code, 'discount_percentage' => $p->discount_percentage,
            'valid_until' => $p->valid_until->format('Y-m-d'), 'is_valid' => $p->isValid(),
            'banner_url' => $p->banner_image ? url('storage/'.$p->banner_image) : null,
        ];
    }
}
