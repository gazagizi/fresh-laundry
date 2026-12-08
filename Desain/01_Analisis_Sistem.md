# Analisis Sistem: Sistem Informasi Laundry "Fresh Laundry"

Dokumen ini jadi dasar pembuatan wireframe, desain UI, dan kode aplikasi.
Sumber datanya: PRD (`Project Akhir Laundry/01. Perencanaan/PRD-fresh-laundry.md`, terutama **bagian 11 Keputusan Aturan Bisnis**), ERD/Class Diagram revisi (`BAB III .../2. Revisi/_sumber PlantUML`), dan BAB I laporan.
Status: **v5, 8 Des 2026**. Sudah disamakan dengan revisi setelah konsultasi dosen (dashboard dihapus, use case 16 + 3 extend, FR01–FR20), aturan bisnis final, dan ERD revisi. Pada v4, tukar poin dipindah ke menu Poin, staff tidak punya tombol tolak/batal, dan ongkos menjadi konfigurasi tetap. Pada v5 (revisi dosen 8 Des), urutan menjadi Registrasi dulu baru Login: FR01 = registrasi akun, FR02 = login, begitu juga nomor use case 1 dan 2. ID halaman wireframe (W-01 Login, W-02 Registrasi) tidak berubah. Kalau ada yang bertentangan, yang dipakai adalah PRD bagian 11 dan BAB III laporan.

---

## 1. Gambaran Sistem
Sistem terdiri dari **satu aplikasi Flutter** yang bisa dijalankan di HP Android dan dibuka lewat browser. Semua pengguna memakai satu halaman login, lalu diarahkan sesuai perannya. Halaman staff dan pemilik bersifat **responsif**: di layar lebar memakai sidebar, di HP memakai bottom nav.

```
              ┌──────────── Login (satu halaman) ────────────┐
              ▼                       ▼                      ▼
     Halaman Pelanggan        Halaman Staff Laundry     Halaman Pemilik
     (HP Android)             (web + HP)                (web + HP)
              └───────────────────────┼──────────────────────┘
                                      ▼
                         REST API Laravel + MySQL
                         (+ FCM untuk notifikasi)
```

## 2. Aktor dan Hak Akses
| Aktor | Deskripsi | Hak Akses |
|---|---|---|
| **Pelanggan** | Konsumen Fresh Laundry yang memakai aplikasi di HP | Registrasi/login, pesan laundry online (termasuk antar-jemput), lacak status, batalkan pesanan sebelum Dicuci, bayar (tunai/transfer/QRIS + unggah bukti), tukar poin dari katalog, pakai kode promo, riwayat pesanan, rating, notifikasi, profil |
| **Staff Laundry** | Karyawan yang melayani konter, memproses cucian, sekaligus menjemput dan mengantar (tidak ada aktor kurir) | Data pelanggan (termasuk membuatkan akun untuk pelanggan konter), order konter, konfirmasi pesanan online, input berat aktual, ubah status cucian, verifikasi pembayaran, tandai pembayaran tunai, nota |
| **Pemilik** | Pemilik usaha. **Mewarisi semua akses staff** | Ditambah: kelola akun staff, layanan dan harga, pengaturan (promo/voucher, katalog penukaran poin, metode pembayaran), laporan pendapatan beserta ringkasan, grafik, dan ekspor PDF/Excel |

> Semua pelanggan **wajib punya akun** (D13). Pelanggan yang datang ke konter tanpa aplikasi dibuatkan akun oleh staff cukup dengan nama dan no HP, dan nanti bisa login memakai akun tersebut.

## 3. Kebutuhan Fungsional
Penomorannya sama dengan BAB III laporan (FR01–FR20). Dashboard tidak lagi menjadi fitur tersendiri.

| Kode | Kebutuhan | Aktor |
|---|---|---|
| FR01 | Sistem dapat melakukan registrasi akun pelanggan | Pelanggan |
| FR02 | Sistem dapat melakukan login dan menampilkan halaman sesuai peran pengguna | Semua pengguna |
| FR03 | Sistem dapat mengelola akun staff (tambah, nonaktifkan, dan ganti password) | Pemilik |
| FR04 | Sistem dapat mengelola data pelanggan, termasuk membuatkan akun untuk pelanggan yang datang ke konter | Staff, Pemilik |
| FR05 | Sistem dapat mengelola layanan dan harga (kiloan dan satuan) | Pemilik |
| FR06 | Sistem dapat mencatat order konter, menghitung harga dari hasil timbangan staff, dan membuat nomor nota unik | Staff |
| FR07 | Sistem dapat menerima pesanan online dengan perkiraan berat untuk harga estimasi, pilihan antar-jemput, jadwal, ongkos antar-jemput, dan kode promo | Pelanggan |
| FR08 | Sistem dapat mengonfirmasi pesanan online dan menghitung harga final dari berat hasil timbangan staff | Staff |
| FR09 | Sistem dapat memperbarui status cucian dan mencatat riwayat perubahannya | Staff |
| FR10 | Sistem dapat menampilkan status dan riwayat status pesanan kepada pelanggan | Pelanggan |
| FR11 | Sistem dapat menerima pembayaran tunai, transfer bank, dan QRIS, menampilkan nomor rekening atau QRIS, serta menerima unggahan bukti bayar | Pelanggan |
| FR12 | Sistem dapat memverifikasi atau menolak bukti pembayaran | Staff |
| FR13 | Sistem dapat mengelola metode pembayaran (rekening bank dan QRIS) | Pemilik |
| FR14 | Sistem dapat mengirim notifikasi saat status pesanan atau pembayaran berubah | Pelanggan, Staff |
| FR15 | Sistem dapat menambahkan poin saat pembayaran lunas dan menukar poin melalui katalog | Pelanggan, Pemilik |
| FR16 | Sistem dapat menampilkan riwayat pesanan dan nota digital yang dapat dicetak atau dibagikan | Pelanggan, Staff |
| FR17 | Sistem dapat membatalkan pesanan selama status cucian belum Dicuci | Pelanggan |
| FR18 | Sistem dapat menampilkan laporan pendapatan beserta ringkasan dan grafiknya, serta mengekspornya ke PDF dan Excel | Pemilik |
| FR19 | Sistem dapat menerima rating dan ulasan setelah pesanan selesai | Pelanggan |
| FR20 | Sistem dapat mengelola promo berupa kode voucher dan banner | Pemilik |

## 4. Kebutuhan Non-Fungsional
| Kode | Aspek | Deskripsi |
|---|---|---|
| NFR01 | Keamanan | Password disimpan dalam bentuk hash (bcrypt). API memakai token (Sanctum), dan setiap endpoint dicek perannya. |
| NFR02 | Keamanan | Pelanggan hanya bisa melihat dan mengubah pesanannya sendiri. |
| NFR03 | Kinerja | Waktu respons API ≤ 3 detik pada koneksi normal. |
| NFR04 | Kemudahan | Pelanggan bisa membuat pesanan dalam < 3 menit. Staff baru bisa memakai sistem setelah pelatihan < 1 jam. |
| NFR05 | Kompatibilitas | Android 8.0 ke atas dan browser modern (Chrome/Edge). Halaman staff/pemilik responsif. |
| NFR06 | Ketersediaan | Database dicadangkan minimal 1 kali sehari. |
| NFR07 | Validasi | Bukti bayar dan gambar QRIS hanya JPG/PNG, maksimal 2 MB. Berat dan jumlah harus > 0. |
| NFR08 | Bahasa | Antarmuka berbahasa Indonesia. |

## 5. Aturan Bisnis
Kode di kolom kedua merujuk ke PRD bagian 11.

| Kode | PRD | Aturan |
|---|---|---|
| AB01 | – | **Nomor nota** dibuat otomatis dengan format `FL-YYMMDD-NNN` (contoh `FL-261117-004`). Nomornya unik dan berurutan per hari. |
| AB02 | B6, B7 | **Harga** = Σ (berat/jumlah × harga per satuan). **Total** = subtotal − diskon promo − potongan tukar poin + ongkos antar-jemput (jika dipakai). |
| AB03 | B6 | Pesanan online memakai **perkiraan berat** (`estimated_weight`) untuk harga estimasi. Harga final ditetapkan setelah staff menimbang (`total_actual_weight`). |
| AB04 | B10 | **Alur status:** `Menunggu Konfirmasi` (khusus online) → `Diterima` → `Dicuci` → `Disetrika` → `Siap Diambil` / `Siap Diantar` → `Selesai`. Pesanan bisa `Dibatalkan` **oleh pelanggan** selama belum berstatus `Dicuci` (FR17). Staff tidak punya tombol tolak/batal. |
| AB05 | – | Setiap perubahan status dicatat di `order_status_logs` (status, waktu, `changed_by`) dan memicu notifikasi ke pelanggan. |
| AB06 | A1, A3, A5 | **Status bayar** (disimpan di `orders.payment_status`): `Belum Bayar` → `Menunggu Verifikasi` (bukti diunggah) → `Lunas`, atau `Ditolak`. Bukti yang ditolak bisa diunggah ulang **tanpa batas**. Yang memverifikasi adalah staff (pemilik juga bisa). Pembayaran **tunai** langsung `Lunas`, ditandai staff saat menerima uang. |
| AB07 | A2 | Pembayaran bisa dilakukan kapan saja setelah harga final. Pesanan hanya bisa `Selesai` jika sudah `Lunas`. |
| AB08 | A4 | **Metode bayar** dikelola pemilik (`payment_methods`): Tunai, Transfer per bank (misalnya BRI, BCA), dan QRIS. Kalau pelanggan memilih bank, tampil nama bank, nomor rekening, dan atas nama. Kalau memilih QRIS, tampil gambar QRIS. Hanya metode yang aktif yang ditampilkan. |
| AB09 | C11 | **Poin** didapat saat pesanan `Lunas`: 1 poin per Rp10.000 (konfigurasi tetap aplikasi). **Penukaran dilakukan di menu Poin** memakai katalog penukaran (`point_rewards`). Penukaran dicatat di `point_transactions` (type `tukar`, `reward_id` terisi, `order_id` masih kosong). Saat pelanggan membuat pesanan berikutnya, potongan yang belum terpakai dipakai otomatis: `order_id` diisi, lalu `orders.points_redeemed` dan `orders.discount` ikut terhitung. |
| AB10 | C12 | **Promo** berupa kode voucher (persen potongan, berlaku sampai tanggal tertentu) dan bisa punya banner. Promo boleh digabung dengan tukar poin. 1 pesanan maksimal 1 kode promo. |
| AB11 | B7 | **Ongkos antar-jemput** berupa tarif tetap Rp5.000 yang disimpan sebagai konfigurasi aplikasi (`config/laundry.php`). Hanya dikenakan jika memilih antar-jemput. |
| AB12 | B8, B9 | Penjemputan dan pengantaran dilakukan oleh **staff**. Pelanggan memilih tanggal dan slot jam jemput. |
| AB13 | D13 | Setiap pelanggan memiliki akun (`customers.user_id` wajib). |
| AB14 | D14 | Nota berupa tampilan/PDF siap cetak yang bisa dibagikan ke WhatsApp, tanpa printer thermal. |
| AB15 | – | Rating hanya bisa diberikan 1 kali per pesanan, setelah status `Selesai`. |
| AB16 | – | Akun yang dinonaktifkan tidak bisa login, tetapi riwayat datanya tetap tersimpan. |

## 6. Daftar Use Case
Mengikuti Use Case Diagram revisi 27 Nov: **16 use case utama + 3 extend**. Logout, Kelola Profil, Dashboard, Notifikasi, dan Cetak Nota tidak ditulis di diagram, tetapi tombol logout dan halaman profil tetap ada di aplikasi.

| No | Use Case | Aktor | FR |
|---|---|---|---|
| 1 | Registrasi Akun | Pelanggan | FR01 |
| 2 | Login | Semua pengguna | FR02 |
| 3 | Pesan Layanan Laundry (extend: **Atur Antar-Jemput**) | Pelanggan | FR07 |
| 4 | Lacak Status Pesanan (extend: **Batalkan Pesanan**) | Pelanggan | FR10, FR14, FR17 |
| 5 | Melakukan Pembayaran (extend: **Upload Bukti Bayar**) | Pelanggan | FR11 |
| 6 | Melihat Riwayat & Nota | Pelanggan | FR16 |
| 7 | Tukar Poin Member | Pelanggan | FR15 |
| 8 | Memberi Rating & Ulasan | Pelanggan | FR19 |
| 9 | Kelola Data Pelanggan | Staff | FR04 |
| 10 | Order Konter | Staff | FR06, FR16 |
| 11 | Proses Pesanan (konfirmasi + timbang + update status) | Staff | FR08, FR09, FR14 |
| 12 | Verifikasi Pembayaran | Staff | FR12, FR15 |
| 13 | Kelola Akun Staff | Pemilik | FR03 |
| 14 | Kelola Layanan & Harga | Pemilik | FR05 |
| 15 | Kelola Promo, Katalog Poin & Metode Bayar (menu Pengaturan) | Pemilik | FR13, FR15, FR20 |
| 16 | Melihat Laporan Pendapatan | Pemilik | FR18 |

> Pemilik digambarkan sebagai **generalisasi** dari Staff. FR14 (notifikasi) berjalan otomatis di dalam use case 4, 5, 11, dan 12.

## 7. Daftar Halaman (Wireframe)
Wireframe ada di `Desain/wireframe/` (lihat README di sana). Totalnya **26 halaman mobile** dan **13 halaman web**. Tidak ada halaman dashboard:
- halaman utama **staff** adalah **Proses Pesanan**;
- halaman utama **pemilik** adalah **Laporan Pendapatan**.

### Bersama (mobile + web)
| ID | Halaman | Isi utama |
|---|---|---|
| W-00 | Splash (mobile) | Logo, nama aplikasi |
| W-01 | Login | Email/no HP, password, tombol Masuk, link Daftar |
| W-02 | Registrasi | Nama, no HP, email, password, alamat |

### Pelanggan (mobile; bottom nav: Beranda · Pesanan · Poin · Profil)
| ID | Halaman | Use case | Isi utama |
|---|---|---|---|
| P-01 | Beranda | – | Sapaan, saldo poin, tombol **Pesan Laundry**, pesanan aktif, layanan & harga, banner promo |
| P-02 | Pesan: Pilih Layanan | 3 | Pilih layanan, **perkiraan berat → harga estimasi**, catatan |
| P-03 | Pesan: Pengambilan | 3 (extend) | Antar sendiri / antar-jemput oleh staff (Rp5.000), alamat, tanggal & slot jam |
| P-04 | Pesan: Konfirmasi | 3 | Ringkasan, kode promo, potongan poin otomatis (dari penukaran yang tersimpan), total perkiraan |
| P-05 | Daftar Pesanan | 4, 6 | Tab Aktif / Riwayat |
| P-06 | Detail & Lacak | 4 (+ extend batal) | Timeline status, rincian, tombol Bayar / Nota / Batalkan (sebelum Dicuci) / Rating |
| P-07 | Pembayaran | 5 (+ extend upload) | Tunai / Transfer BRI / Transfer BCA / QRIS, info rekening atau QRIS, unggah bukti |
| P-08 | Nota Digital | 6 | Nota, bagikan/unduh PDF |
| P-09 | Poin Member | 7 | Saldo poin, **tukar poin dari katalog**, potongan tersimpan, riwayat poin |
| P-10 | Notifikasi | (FR14) | Daftar notifikasi |
| P-11 | Rating & Ulasan | 8 | Bintang 1–5, ulasan |
| P-12 | Profil | – | Data diri, ubah password, logout |

### Staff Laundry (mobile: bottom nav Beranda · Order Konter · Verifikasi · Pelanggan · Akun; web: sidebar)
| ID | Halaman | Use case | Isi utama |
|---|---|---|---|
| S-01 | **Beranda: Proses Pesanan** | 11 | Jumlah pesanan per status, cari, filter status, daftar pesanan |
| S-02 | Konfirmasi & Timbang | 11 | Pesanan online menunggu konfirmasi, input berat hasil timbang, harga final, tombol Konfirmasi |
| S-03 | Detail & Ubah Status | 11 | Rincian, tombol status berikutnya, riwayat status |
| S-04 | Order Konter | 10 | Cari pelanggan atau buat akun baru, layanan, berat timbang, total, tunai/bayar nanti |
| S-05 | Verifikasi Pembayaran | 12 | Daftar bukti, foto bukti, Terima / Tolak (dengan alasan) |
| S-06 | Data Pelanggan | 9 | Daftar, cari, tambah/ubah pelanggan |
| S-07 | Nota | (FR16) | Nota siap cetak / PDF / bagikan WA |

### Pemilik (mobile: bottom nav Beranda · Pesanan · Layanan · Pengaturan · Akun; web: sidebar; bisa membuka semua halaman staff)
| ID | Halaman | Use case | Isi utama |
|---|---|---|---|
| O-01 | **Beranda: Laporan Pendapatan** | 16 | Filter periode, pendapatan hari ini/bulan ini, jumlah transaksi, grafik, layanan terlaris, rincian transaksi, ekspor PDF/Excel |
| O-02 | Layanan & Harga | 14 | Tabel layanan (kategori, satuan, harga, status) |
| O-03 | Akun Staff | 13 | Daftar staff, tambah, nonaktifkan, ganti password |
| O-04 | Pengaturan | 15 | Tab Promo · Katalog Poin · Metode Bayar |

## 8. Alur Utama (User Flow)
**A. Pesanan online (pelanggan → staff)**
1. Pelanggan login → Beranda → **Pesan Laundry** → pilih layanan + perkiraan berat (harga estimasi) → pilih antar-jemput + jadwal → konfirmasi (kode promo, potongan poin otomatis jika ada penukaran tersimpan) → kirim *(Menunggu Konfirmasi)*.
2. Staff membuka **Proses Pesanan** (halaman utama) → pilih pesanan Menunggu Konfirmasi → Konfirmasi → menjemput cucian → timbang → input berat aktual → harga final *(Diterima)*.
3. Staff mengubah status: Dicuci → Disetrika → Siap Diambil/Diantar. Pelanggan mendapat notifikasi di setiap perubahan.
4. Pelanggan membuka **Detail Pesanan** → Bayar → pilih metode → (transfer/QRIS) lihat info rekening/QRIS → unggah bukti *(Menunggu Verifikasi)*.
5. Staff membuka **Verifikasi Pembayaran** → Terima *(Lunas, poin bertambah)* atau Tolak *(Ditolak → pelanggan unggah ulang)*.
6. Cucian diambil atau diantar staff → staff set **Selesai** (hanya jika Lunas) → pelanggan bisa memberi rating.

**B. Order konter**
1. Staff membuka **Buat Order Konter** → cari pelanggan, atau buat akun baru (nama + no HP) → pilih layanan → input berat → total otomatis → simpan *(Diterima)* → nota.
2. Bayar tunai langsung (*Lunas*), atau bayar nanti.
3. Proses status sama dengan alur A langkah 3 dan 6.

**C. Pengaturan & laporan (pemilik)**
Pemilik login → langsung masuk **Laporan Pendapatan** (halaman utama) → pilih periode → ekspor PDF/Excel. Layanan & harga, akun staff, dan **Pengaturan** (promo, katalog poin, metode bayar) dibuka dari menu.

## 9. Skema Database (mengikuti ERD revisi, 13 tabel)
| Tabel | Kolom utama |
|---|---|
| `users` | user_id, name, email, phone, password_hash, role (pelanggan/staff/pemilik), is_active, created_at |
| `customers` | customer_id, **user_id (wajib)**, address, points |
| `services` | service_id, service_name, category (kiloan/satuan), unit (kg/pcs), price_per_unit, is_active |
| `orders` | order_id, **no_nota (unik)**, customer_id, handled_by, promo_id, order_type (konter/online), **estimated_weight**, total_actual_weight, pickup_address, pickup_schedule, **delivery_fee**, discount, points_redeemed, total_price, order_status, payment_status (belum bayar/menunggu verifikasi/lunas/ditolak), created_at |
| `order_items` | item_id, order_id, service_id, quantity_or_weight, subtotal |
| `order_status_logs` | log_id, order_id, status, **changed_by**, timestamp |
| `payment_methods` | method_id, type (tunai/transfer/qris), bank_name, account_number, account_holder, qris_image, is_active |
| `payments` | payment_id, order_id, **method_id**, amount, proof_image_url, verified_by, verified_at, note, created_at |
| `promos` | promo_id, promo_code, discount_percentage, valid_until, banner_image |
| `point_rewards` | reward_id, reward_name, points_required, discount_value, is_active |
| `point_transactions` | transaction_id, customer_id, order_id, reward_id, type (dapat/tukar), points, created_at |
| `ratings` | rating_id, order_id, customer_id, score, review_text, created_at |
| `notifications` | notification_id, user_id, order_id, message, is_read, created_at |

**Relasi:** users 1–1 customers · users 1–N notifications · users 1–N orders (handled_by) · customers 1–N orders · customers 1–N point_transactions · customers 1–N ratings · orders 1–N order_items · services 1–N order_items · orders 1–N order_status_logs · orders 1–N payments · payment_methods 1–N payments · promos 0..1–N orders · point_rewards 0..1–N point_transactions · orders 0..1–N point_transactions · orders 1–0..1 ratings.

> ERD tetap 13 tabel, tanpa tabel `settings`. Ongkos antar-jemput (Rp5.000) dan aturan dapat poin (1 poin per Rp10.000) disimpan sebagai konfigurasi tetap aplikasi di `config/laundry.php`, dan nilainya bisa diatur lewat `.env` (contohnya ada di `.env.example`).

## 10. Data Contoh (D15)
| Layanan | Kategori | Harga |
|---|---|---|
| Cuci Setrika | Kiloan | Rp7.000/kg |
| Cuci Saja | Kiloan | Rp5.000/kg |
| Setrika Saja | Kiloan | Rp4.000/kg |
| Selimut | Satuan | Rp15.000/pcs |
| Bed Cover | Satuan | Rp25.000/pcs |
| Jaket | Satuan | Rp10.000/pcs |

Data contoh lainnya:
- **Ongkos antar-jemput:** Rp5.000.
- **Metode bayar:** Tunai, Transfer BRI, Transfer BCA, dan QRIS.
- **Katalog poin:** Potongan Rp5.000 (50 poin), Rp10.000 (100 poin), dan Rp25.000 (250 poin).
- **Promo:** HEMAT10 (10%).

Tidak ada layanan express.
