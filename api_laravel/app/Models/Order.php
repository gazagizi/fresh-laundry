<?php

namespace App\Models;

use App\Support\HasUuidKey;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Order extends Model
{
    use HasUuidKey;

    const UPDATED_AT = null;

    // Urutan status cucian (aturan AB04)
    const STATUS_FLOW = ['menunggu konfirmasi', 'diterima', 'dicuci', 'disetrika', 'siap diambil', 'selesai'];
    const STATUS_SIAP_DIANTAR = 'siap diantar';
    const STATUS_BATAL = 'dibatalkan';

    protected $primaryKey = 'order_id';

    protected $fillable = [
        'no_nota', 'customer_id', 'handled_by', 'promo_id', 'order_type', 'estimated_weight', 'total_actual_weight',
        'pickup_address', 'pickup_schedule', 'delivery_fee', 'discount', 'points_redeemed', 'total_price',
        'order_status', 'payment_status',
    ];

    protected function casts(): array
    {
        return [
            'estimated_weight' => 'float', 'total_actual_weight' => 'float', 'delivery_fee' => 'float',
            'discount' => 'float', 'points_redeemed' => 'integer', 'total_price' => 'float',
            'pickup_schedule' => 'datetime', 'created_at' => 'datetime',
        ];
    }

    public function customer(): BelongsTo
    {
        return $this->belongsTo(Customer::class, 'customer_id', 'customer_id');
    }

    public function handler(): BelongsTo
    {
        return $this->belongsTo(User::class, 'handled_by', 'user_id');
    }

    public function promo(): BelongsTo
    {
        return $this->belongsTo(Promo::class, 'promo_id', 'promo_id');
    }

    public function items(): HasMany
    {
        return $this->hasMany(OrderItem::class, 'order_id', 'order_id');
    }

    public function statusLogs(): HasMany
    {
        return $this->hasMany(OrderStatusLog::class, 'order_id', 'order_id')->orderBy('timestamp');
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class, 'order_id', 'order_id')->latest('created_at');
    }

    public function rating(): HasOne
    {
        return $this->hasOne(Rating::class, 'order_id', 'order_id');
    }

    public function isPickup(): bool
    {
        return ! empty($this->pickup_address);
    }

    /** Status berikutnya yang boleh dipilih staff. */
    public function nextStatus(): ?string
    {
        return match ($this->order_status) {
            'diterima' => 'dicuci',
            'dicuci' => 'disetrika',
            'disetrika' => $this->isPickup() ? self::STATUS_SIAP_DIANTAR : 'siap diambil',
            'siap diambil', self::STATUS_SIAP_DIANTAR => 'selesai',
            default => null,
        };
    }
}
