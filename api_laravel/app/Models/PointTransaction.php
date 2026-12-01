<?php

namespace App\Models;

use App\Support\HasUuidKey;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PointTransaction extends Model
{
    use HasUuidKey;

    const UPDATED_AT = null;

    protected $primaryKey = 'transaction_id';

    protected $fillable = ['customer_id', 'order_id', 'reward_id', 'type', 'points'];

    protected function casts(): array
    {
        return ['points' => 'integer', 'created_at' => 'datetime'];
    }

    public function reward(): BelongsTo
    {
        return $this->belongsTo(PointReward::class, 'reward_id', 'reward_id');
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class, 'order_id', 'order_id');
    }
}
