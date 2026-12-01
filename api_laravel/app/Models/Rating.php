<?php

namespace App\Models;

use App\Support\HasUuidKey;
use Illuminate\Database\Eloquent\Model;

class Rating extends Model
{
    use HasUuidKey;

    const UPDATED_AT = null;

    protected $primaryKey = 'rating_id';

    protected $fillable = ['order_id', 'customer_id', 'score', 'review_text'];

    protected function casts(): array
    {
        return ['score' => 'integer', 'created_at' => 'datetime'];
    }
}
