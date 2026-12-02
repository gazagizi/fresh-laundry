# Fresh Laundry

Sistem Informasi Laundry "Fresh Laundry" berbasis mobile dan web.
Project akhir mata kuliah Rekayasa Perangkat Lunak, Program Studi Teknik Informatika, Universitas Semarang.

## Isi repository
| Folder | Isi |
|---|---|
| `api_laravel/` | REST API (Laravel 12, Sanctum, MySQL) |
| `app_flutter/` | Satu aplikasi Flutter untuk pelanggan, staff laundry, dan pemilik (Android + Web) |
| `Desain/` | Analisis sistem dan wireframe (SVG, bisa diimpor ke Figma) |
| `Screenshot/` | Tangkapan layar aplikasi (web dan HP) untuk laporan |

## Pengguna dan fitur
- **Pelanggan** (HP): registrasi, pesan laundry dengan perkiraan berat dan harga estimasi, antar-jemput, lacak status, batalkan pesanan sebelum dicuci, bayar (tunai/transfer bank/QRIS + unggah bukti), tukar poin dari katalog, riwayat dan nota digital, notifikasi, rating.
- **Staff Laundry** (web + HP): proses pesanan (konfirmasi, timbang, ubah status), order konter, verifikasi pembayaran, data pelanggan.
- **Pemilik** (web + HP): laporan pendapatan beserta grafik dan ekspor PDF/Excel, layanan dan harga, akun staff, pengaturan promo, katalog poin, dan metode bayar. Pemilik juga bisa membuka semua halaman staff.

## Menjalankan di komputer lokal
Kebutuhan: XAMPP (PHP 8.2 + MySQL), Composer, Flutter 3.44.

**1. Database dan API**
```bash
# nyalakan MySQL dari XAMPP Control Panel, lalu buat database fresh_laundry
cd api_laravel
php composer.phar install        # atau: composer install
copy .env.example .env           # lalu sesuaikan DB_* jika perlu
php artisan key:generate
php artisan migrate --seed
php artisan storage:link
php artisan serve
```
API berjalan di `http://127.0.0.1:8000/api`.

**2. Aplikasi Flutter**
```bash
cd app_flutter
flutter pub get
flutter run -d chrome                                   # versi web
flutter run -d <id-hp> --dart-define=API_URL=http://<IP-laptop>:8000/api   # HP Android
```
Untuk HP Android sungguhan, jalankan API dengan `php artisan serve --host=0.0.0.0` dan pastikan HP satu jaringan WiFi dengan laptop.
Emulator Android otomatis memakai `http://10.0.2.2:8000/api`.

### Push notification (FCM, khusus Android)
Notifikasi di HP Android dikirim lewat Firebase Cloud Messaging. Di web, notifikasi tetap muncul di menu lonceng. Kedua file berikut berisi kunci, jadi **tidak ikut di-commit**. Minta file ke anggota tim yang mengelola project Firebase:
- `app_flutter/android/app/google-services.json`
- `api_laravel/storage/app/firebase/firebase-adminsdk.json` (kunci service account; lokasi lain bisa diatur lewat `FCM_CREDENTIALS` di `.env`)

Token perangkat disimpan per sesi login di tabel bawaan Sanctum `personal_access_tokens` (kolom `fcm_token`), sehingga 13 tabel pada ERD tidak berubah. Saat logout, token ikut terhapus. Tanpa kedua file tersebut aplikasi tetap berjalan, hanya push notification yang tidak terkirim.

### Mencoba di HP Android sungguhan
1. HP dan laptop tersambung ke WiFi yang sama. Profil jaringan WiFi di laptop diatur ke Private.
2. Buka port 8000 di Windows Firewall (PowerShell sebagai Administrator):
   `New-NetFirewallRule -DisplayName "Fresh Laundry API (8000)" -Direction Inbound -Protocol TCP -LocalPort 8000 -Action Allow -Profile Private`
3. Jalankan API: `php artisan serve --host=0.0.0.0 --port=8000`
4. Build APK dengan IP laptop: `flutter build apk --release --dart-define=API_URL=http://<IP-laptop>:8000/api`
5. Cek dari browser HP: `http://<IP-laptop>:8000/up` harus menampilkan halaman "Application up", dan `http://<IP-laptop>:8000/api/services` menampilkan `{"message":"Unauthenticated."}`. Kalau halaman gagal dimuat, cek lagi firewall, IP, dan WiFi.

## Akun contoh (dari seeder)
Semua akun contoh memakai password `password`.

| Peran | Login |
|---|---|
| Pemilik | pemilik@freshlaundry.test |
| Staff | andi@freshlaundry.test |
| Pelanggan | 081300000001 (Rina) |

Pelanggan yang dibuatkan akun oleh staff di konter memakai password awal sama dengan nomor HP-nya.

## Konfigurasi tetap
Diatur di `api_laravel/config/laundry.php` (bisa diubah lewat `.env`):
- `LAUNDRY_DELIVERY_FEE`: ongkos antar-jemput (default Rp5.000)
- `LAUNDRY_RUPIAH_PER_POINT`: belanja per 1 poin (default Rp10.000)

## Pengujian API
Skrip uji alur lengkap (51 skenario) ada di `api_laravel/tests/uji_api.py`. Jalankan saat API menyala:
```bash
python api_laravel/tests/uji_api.py
```

## Tim
- Ghaza Atnandha Devgan – G.231.24.0115
- Dinda Rista Milenia – G.231.24.0129
- Ega Andra Irawan – G.231.24.0119
