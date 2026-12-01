<?php

namespace App\Models;

use App\Support\HasUuidKey;
use Illuminate\Database\Eloquent\Model;

class Promo extends Model
{
    use HasUuidKey;

    public $timestamps = false;

    protected $primaryKey = 'promo_id';

    protected $fillable = ['promo_code', 'discount_percentage', 'valid_until', 'banner_image'];

    protected function casts(): array
    {
        return ['discount_percentage' => 'float', 'valid_until' => 'date:Y-m-d'];
    }

    public function isValid(): bool
    {
        return $this->valid_until->endOfDay()->isFuture();
    }
}
