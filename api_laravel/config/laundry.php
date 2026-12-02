<?php

return [
    // Ongkos antar-jemput tarif tetap (aturan B7)
    'delivery_fee' => (int) env('LAUNDRY_DELIVERY_FEE', 5000),

    // Belanja (Rp) untuk mendapat 1 poin (aturan C11)
    'rupiah_per_point' => (int) env('LAUNDRY_RUPIAH_PER_POINT', 10000),

    // Slot jam penjemputan (aturan B9)
    'pickup_slots' => ['08.00-10.00', '10.00-12.00', '13.00-15.00', '15.00-17.00'],

    // Batas unggah gambar bukti bayar / QRIS (KB)
    'max_upload_kb' => 2048,

    // Kunci service account Firebase untuk push notification (FCM, hanya Android)
    'fcm_credentials' => env('FCM_CREDENTIALS', storage_path('app/firebase/firebase-adminsdk.json')),
];
