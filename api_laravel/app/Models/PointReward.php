<?php

namespace App\Models;

use App\Support\HasUuidKey;
use Illuminate\Database\Eloquent\Model;

class PointReward extends Model
{
    use HasUuidKey;

    public $timestamps = false;

    protected $primaryKey = 'reward_id';

    protected $fillable = ['reward_name', 'points_required', 'discount_value', 'is_active'];

    protected function casts(): array
    {
        return ['points_required' => 'integer', 'discount_value' => 'float', 'is_active' => 'boolean'];
    }
}
