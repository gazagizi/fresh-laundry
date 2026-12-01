<?php

namespace App\Models;

use App\Support\HasUuidKey;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class OrderItem extends Model
{
    use HasUuidKey;

    public $timestamps = false;

    protected $primaryKey = 'item_id';

    protected $fillable = ['order_id', 'service_id', 'quantity_or_weight', 'subtotal'];

    protected function casts(): array
    {
        return ['quantity_or_weight' => 'float', 'subtotal' => 'float'];
    }

    public function order(): BelongsTo
    {
        return $this->belongsTo(Order::class, 'order_id', 'order_id');
    }

    public function service(): BelongsTo
    {
        return $this->belongsTo(Service::class, 'service_id', 'service_id');
    }
}
