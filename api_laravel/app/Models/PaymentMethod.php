<?php

namespace App\Models;

use App\Support\HasUuidKey;
use Illuminate\Database\Eloquent\Model;

class PaymentMethod extends Model
{
    use HasUuidKey;

    public $timestamps = false;

    protected $primaryKey = 'method_id';

    protected $fillable = ['type', 'bank_name', 'account_number', 'account_holder', 'qris_image', 'is_active'];

    protected $appends = ['qris_url'];

    protected function casts(): array
    {
        return ['is_active' => 'boolean'];
    }

    public function getQrisUrlAttribute(): ?string
    {
        return $this->qris_image ? url('storage/'.$this->qris_image) : null;
    }
}
