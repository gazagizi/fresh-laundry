<?php

namespace App\Support;

use Illuminate\Database\Eloquent\Concerns\HasUuids;

/**
 * Primary key berupa UUID (VARCHAR 36) sesuai ERD.
 */
trait HasUuidKey
{
    use HasUuids;

    public function getIncrementing(): bool
    {
        return false;
    }

    public function getKeyType(): string
    {
        return 'string';
    }
}
