<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

// Token FCM disimpan per sesi login (tabel bawaan Sanctum), sehingga 13 tabel ERD tidak berubah.
// Saat logout, baris token login terhapus dan token FCM ikut hilang.
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('personal_access_tokens', function (Blueprint $table) {
            $table->string('fcm_token', 255)->nullable()->after('abilities')->index();
        });
    }

    public function down(): void
    {
        Schema::table('personal_access_tokens', function (Blueprint $table) {
            $table->dropIndex(['fcm_token']);
            $table->dropColumn('fcm_token');
        });
    }
};
