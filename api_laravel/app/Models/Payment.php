<?php

namespace App\Models;

use App\Support\HasUuidKey;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Payment extends Model
{
    use HasUuidKey;

    const UPDATED_AT = null;

    protected $primaryKey = 'payment_id';

    protected $fillable = ['order_id', 'method_id', 'amount', 'proof_image_url', 'verified_by', 'verified_at', 'note'];

    protected $appends = ['proof_url'];

    protected function casts(): array
    {
        return ['amount' => 'float', 'verified_at' => 'datetime', 'created_at' => 'datetime'];
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class, 'order_id', 'order_id');
    }

    public function method(): BelongsTo
    {
        return $this->belongsTo(PaymentMethod::class, 'method_id', 'method_id');
    }

    public function getProofUrlAttribute(): ?string
    {
        return $this->proof_image_url ? url('storage/'.$this->proof_image_url) : null;
    }
}
