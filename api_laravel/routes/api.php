<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CustomerController;
use App\Http\Controllers\Api\OrderController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\PointController;
use App\Http\Controllers\Api\RatingController;
use App\Http\Controllers\Api\ReportController;
use App\Http\Controllers\Api\ServiceController;
use App\Http\Controllers\Api\SettingController;
use App\Http\Controllers\Api\StaffController;
use Illuminate\Support\Facades\Route;

// Akun
Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:10,1');

Route::middleware('auth:sanctum')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/me', [AuthController::class, 'me']);
    Route::put('/me', [AuthController::class, 'updateProfile']);
    Route::put('/me/password', [AuthController::class, 'changePassword']);
    Route::post('/me/fcm-token', [AuthController::class, 'saveFcmToken']);
    Route::post('/me/fcm-status', [AuthController::class, 'fcmStatus']);
    Route::get('/notifications', [AuthController::class, 'notifications']);
    Route::put('/notifications/read', [AuthController::class, 'readNotifications']);

    // Data bersama
    Route::get('/services', [ServiceController::class, 'index']);
    Route::get('/payment-methods', [PaymentController::class, 'methods']);
    Route::get('/promos', [SettingController::class, 'activePromos']);

    // Pesanan (akses dicek di controller)
    Route::post('/orders', [OrderController::class, 'store'])->middleware('role:pelanggan,staff,pemilik');
    Route::get('/orders/{id}', [OrderController::class, 'show'])->whereUuid('id');
    Route::get('/orders/{id}/receipt', [OrderController::class, 'receipt'])->whereUuid('id');
    Route::post('/payments', [PaymentController::class, 'store']);

    // Pelanggan
    Route::middleware('role:pelanggan')->group(function () {
        Route::post('/orders/estimate', [OrderController::class, 'estimate']);
        Route::get('/orders/history', [OrderController::class, 'history']);
        Route::put('/orders/{id}/cancel', [OrderController::class, 'cancel']);
        Route::post('/orders/{id}/rating', [RatingController::class, 'store']);
        Route::get('/points', [PointController::class, 'index']);
        Route::post('/points/redeem', [PointController::class, 'redeem']);
    });

    // Staff laundry (pemilik mewarisi akses staff)
    Route::middleware('role:staff,pemilik')->group(function () {
        Route::get('/orders', [OrderController::class, 'index']);
        Route::put('/orders/{id}/confirm', [OrderController::class, 'confirm']);
        Route::put('/orders/{id}/status', [OrderController::class, 'updateStatus']);
        Route::get('/payments', [PaymentController::class, 'index']);
        Route::put('/payments/{id}/verify', [PaymentController::class, 'verify']);
        Route::put('/payments/{id}/reject', [PaymentController::class, 'reject']);
        Route::get('/customers', [CustomerController::class, 'index']);
        Route::post('/customers', [CustomerController::class, 'store']);
        Route::put('/customers/{id}', [CustomerController::class, 'update']);
    });

    // Pemilik
    Route::middleware('role:pemilik')->group(function () {
        Route::get('/staff', [StaffController::class, 'index']);
        Route::post('/staff', [StaffController::class, 'store']);
        Route::put('/staff/{id}', [StaffController::class, 'update']);
        Route::post('/services', [ServiceController::class, 'store']);
        Route::put('/services/{id}', [ServiceController::class, 'update']);
        Route::get('/settings', [SettingController::class, 'index']);
        Route::post('/settings/{jenis}/{id?}', [SettingController::class, 'save']);
        Route::delete('/settings/promo/{id}', [SettingController::class, 'destroyPromo']);
        Route::get('/reports', [ReportController::class, 'index']);
        Route::get('/reports/export', [ReportController::class, 'export']);
    });
});
