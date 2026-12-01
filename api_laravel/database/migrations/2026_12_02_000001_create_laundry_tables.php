<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Tabel inti Fresh Laundry, mengikuti ERD (13 tabel termasuk users).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('customers', function (Blueprint $table) {
            $table->uuid('customer_id')->primary();
            $table->uuid('user_id')->unique();
            $table->text('address')->nullable();
            $table->integer('points')->default(0);
            $table->foreign('user_id')->references('user_id')->on('users')->cascadeOnDelete();
        });

        Schema::create('services', function (Blueprint $table) {
            $table->uuid('service_id')->primary();
            $table->string('service_name', 100);
            $table->enum('category', ['kiloan', 'satuan']);
            $table->enum('unit', ['kg', 'pcs']);
            $table->decimal('price_per_unit', 10, 2);
            $table->boolean('is_active')->default(true);
        });

        Schema::create('promos', function (Blueprint $table) {
            $table->uuid('promo_id')->primary();
            $table->string('promo_code', 50)->unique();
            $table->decimal('discount_percentage', 5, 2);
            $table->date('valid_until');
            $table->string('banner_image', 255)->nullable();
        });

        Schema::create('orders', function (Blueprint $table) {
            $table->uuid('order_id')->primary();
            $table->string('no_nota', 20)->unique();
            $table->uuid('customer_id');
            $table->uuid('handled_by')->nullable();
            $table->uuid('promo_id')->nullable();
            $table->enum('order_type', ['konter', 'online']);
            $table->decimal('estimated_weight', 5, 2)->nullable();
            $table->decimal('total_actual_weight', 5, 2)->nullable();
            $table->text('pickup_address')->nullable();
            $table->dateTime('pickup_schedule')->nullable();
            $table->decimal('delivery_fee', 10, 2)->default(0);
            $table->decimal('discount', 10, 2)->default(0);
            $table->integer('points_redeemed')->default(0);
            $table->decimal('total_price', 10, 2)->default(0);
            $table->string('order_status', 30);
            $table->enum('payment_status', ['belum bayar', 'menunggu verifikasi', 'lunas', 'ditolak'])->default('belum bayar');
            $table->timestamp('created_at')->useCurrent();
            $table->foreign('customer_id')->references('customer_id')->on('customers');
            $table->foreign('handled_by')->references('user_id')->on('users')->nullOnDelete();
            $table->foreign('promo_id')->references('promo_id')->on('promos')->nullOnDelete();
            $table->index(['order_status', 'created_at']);
        });

        Schema::create('order_items', function (Blueprint $table) {
            $table->uuid('item_id')->primary();
            $table->uuid('order_id');
            $table->uuid('service_id');
            $table->decimal('quantity_or_weight', 5, 2);
            $table->decimal('subtotal', 10, 2);
            $table->foreign('order_id')->references('order_id')->on('orders')->cascadeOnDelete();
            $table->foreign('service_id')->references('service_id')->on('services');
        });

        Schema::create('order_status_logs', function (Blueprint $table) {
            $table->uuid('log_id')->primary();
            $table->uuid('order_id');
            $table->string('status', 30);
            $table->uuid('changed_by')->nullable();
            $table->timestamp('timestamp')->useCurrent();
            $table->foreign('order_id')->references('order_id')->on('orders')->cascadeOnDelete();
            $table->foreign('changed_by')->references('user_id')->on('users')->nullOnDelete();
        });

        Schema::create('payment_methods', function (Blueprint $table) {
            $table->uuid('method_id')->primary();
            $table->enum('type', ['tunai', 'transfer', 'qris']);
            $table->string('bank_name', 50)->nullable();
            $table->string('account_number', 30)->nullable();
            $table->string('account_holder', 100)->nullable();
            $table->string('qris_image', 255)->nullable();
            $table->boolean('is_active')->default(true);
        });

        Schema::create('payments', function (Blueprint $table) {
            $table->uuid('payment_id')->primary();
            $table->uuid('order_id');
            $table->uuid('method_id');
            $table->decimal('amount', 10, 2);
            $table->string('proof_image_url', 255)->nullable();
            $table->uuid('verified_by')->nullable();
            $table->timestamp('verified_at')->nullable();
            $table->text('note')->nullable();
            $table->timestamp('created_at')->useCurrent();
            $table->foreign('order_id')->references('order_id')->on('orders')->cascadeOnDelete();
            $table->foreign('method_id')->references('method_id')->on('payment_methods');
            $table->foreign('verified_by')->references('user_id')->on('users')->nullOnDelete();
        });

        Schema::create('point_rewards', function (Blueprint $table) {
            $table->uuid('reward_id')->primary();
            $table->string('reward_name', 100);
            $table->integer('points_required');
            $table->decimal('discount_value', 10, 2);
            $table->boolean('is_active')->default(true);
        });

        Schema::create('point_transactions', function (Blueprint $table) {
            $table->uuid('transaction_id')->primary();
            $table->uuid('customer_id');
            $table->uuid('order_id')->nullable();
            $table->uuid('reward_id')->nullable();
            $table->enum('type', ['dapat', 'tukar']);
            $table->integer('points');
            $table->timestamp('created_at')->useCurrent();
            $table->foreign('customer_id')->references('customer_id')->on('customers')->cascadeOnDelete();
            $table->foreign('order_id')->references('order_id')->on('orders')->nullOnDelete();
            $table->foreign('reward_id')->references('reward_id')->on('point_rewards')->nullOnDelete();
        });

        Schema::create('ratings', function (Blueprint $table) {
            $table->uuid('rating_id')->primary();
            $table->uuid('order_id')->unique();
            $table->uuid('customer_id');
            $table->integer('score');
            $table->text('review_text')->nullable();
            $table->timestamp('created_at')->useCurrent();
            $table->foreign('order_id')->references('order_id')->on('orders')->cascadeOnDelete();
            $table->foreign('customer_id')->references('customer_id')->on('customers')->cascadeOnDelete();
        });

        Schema::create('notifications', function (Blueprint $table) {
            $table->uuid('notification_id')->primary();
            $table->uuid('user_id');
            $table->uuid('order_id')->nullable();
            $table->text('message');
            $table->boolean('is_read')->default(false);
            $table->timestamp('created_at')->useCurrent();
            $table->foreign('user_id')->references('user_id')->on('users')->cascadeOnDelete();
            $table->foreign('order_id')->references('order_id')->on('orders')->nullOnDelete();
        });
    }

    public function down(): void
    {
        foreach (['notifications', 'ratings', 'point_transactions', 'point_rewards', 'payments', 'payment_methods',
                  'order_status_logs', 'order_items', 'orders', 'promos', 'services', 'customers'] as $t) {
            Schema::dropIfExists($t);
        }
    }
};
