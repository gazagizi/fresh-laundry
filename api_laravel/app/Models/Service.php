<?php

namespace App\Models;

use App\Support\HasUuidKey;
use Illuminate\Database\Eloquent\Model;

class Service extends Model
{
    use HasUuidKey;

    public $timestamps = false;

    protected $primaryKey = 'service_id';

    protected $fillable = ['service_name', 'category', 'unit', 'price_per_unit', 'is_active'];

    protected function casts(): array
    {
        return ['price_per_unit' => 'float', 'is_active' => 'boolean'];
    }
}
