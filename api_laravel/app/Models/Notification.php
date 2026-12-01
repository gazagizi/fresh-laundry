<?php

namespace App\Models;

use App\Support\HasUuidKey;
use Illuminate\Database\Eloquent\Model;

class Notification extends Model
{
    use HasUuidKey;

    const UPDATED_AT = null;

    protected $primaryKey = 'notification_id';

    protected $fillable = ['user_id', 'order_id', 'message', 'is_read'];

    protected function casts(): array
    {
        return ['is_read' => 'boolean', 'created_at' => 'datetime'];
    }
}
