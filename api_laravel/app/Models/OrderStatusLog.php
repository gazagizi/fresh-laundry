<?php

namespace App\Models;

use App\Support\HasUuidKey;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class OrderStatusLog extends Model
{
    use HasUuidKey;

    public $timestamps = false;

    protected $primaryKey = 'log_id';

    protected $fillable = ['order_id', 'status', 'changed_by', 'timestamp'];

    protected function casts(): array
    {
        return ['timestamp' => 'datetime'];
    }

    public function changer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'changed_by', 'user_id');
    }
}
