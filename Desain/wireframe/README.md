# Wireframe Fresh Laundry (low-fidelity)

Wireframe dibuat dalam format **SVG** supaya bisa langsung diimpor ke Figma sebagai layer yang bisa diedit.
Isi tiap halaman mengikuti `../01_Analisis_Sistem.md` (bagian 7: Daftar Halaman).

## Struktur folder
```
wireframe/
├── Mobile/                 ← ukuran HP 360 × 800 (halaman panjang = bisa di-scroll)
│   ├── 1. Umum/            01 Splash, 02 Login, 03 Registrasi
│   ├── 2. Pelanggan/       01 Beranda, 02 Pesan Laundry (3 langkah), 03 Pesanan & Lacak, 04 Pembayaran & Nota,
│   │                       05 Poin Member, 06 Notifikasi, 07 Rating, 08 Profil
│   ├── 3. Staff/           01 Beranda - Proses Pesanan (daftar + Konfirmasi & Timbang + Detail & Ubah Status),
│   │                       02 Order Konter, 03 Verifikasi Pembayaran, 04 Data Pelanggan, 05 Nota
│   └── 4. Pemilik/         01 Beranda - Laporan Pendapatan, 02 Layanan & Harga, 03 Akun Staff,
│                           04 Pengaturan (promo, katalog poin, metode bayar)
├── Web/                    ← ukuran laptop 1440 × 900 (sidebar kiri)
│   ├── 1. Umum/            01 Login, 02 Registrasi
│   ├── 2. Staff/           (7 halaman, sama seperti versi mobile staff)
│   └── 3. Pemilik/         (4 halaman; menu sidebar pemilik juga memuat halaman staff)
├── _pratinjau/             gambar ringkasan semua halaman per peran (PNG)
└── _generator/wf.py        skrip pembuat SVG (ubah isi di sini lalu jalankan ulang)
```
Total: **26 halaman mobile + 13 halaman web**. Sudah disesuaikan dengan revisi setelah konsultasi dosen (27 Nov 2026): tidak ada dashboard. Halaman utama staff = Proses Pesanan, halaman utama pemilik = Laporan Pendapatan, dan promo/katalog poin/metode bayar digabung di satu menu Pengaturan. Tukar poin dilakukan di menu Poin pelanggan, staff tidak punya tombol tolak/batal pesanan, dan ongkos antar-jemput menjadi konfigurasi tetap aplikasi (revisi 2 Des 2026).
Pelanggan hanya dibuat versi mobile karena pelanggan memakai aplikasi Android.

## Cara memasukkan ke Figma
1. Buat file Figma baru, misalnya **"Fresh Laundry – Wireframe"**.
2. Buat 2 page: **Mobile** dan **Web**.
3. Di page **Mobile**, seret (drag & drop) semua file `.svg` dari folder `Mobile/...` ke kanvas. Bisa juga lewat menu **File → Place image / Import**.
   - Setiap SVG otomatis menjadi satu **frame**, dan nama frame mengikuti nama file (misalnya `P-01_Beranda`).
   - Teks, kotak, dan tombol menjadi layer terpisah yang bisa diedit.
4. Rapikan per peran memakai **Section** di Figma (Umum, Pelanggan, Staff, Pemilik), mengikuti urutan nomor folder.
5. Ulangi untuk page **Web** dengan file dari folder `Web/...`.
6. Kalau font tidak muncul, ganti ke **Inter** (sudah tersedia di Figma).

## Keterangan
- Kotak kuning bergaris putus-putus adalah **catatan desain** (rujukan kode aturan PRD bagian 11, misalnya A4, B6, C11). Hapus atau sembunyikan sebelum presentasi.
- Kotak dengan tanda silang adalah tempat gambar, logo, atau foto.
- Semua warna sengaja abu-abu (low-fi). Warna, font, dan ikon final dibuat di tahap **Desain UI (hi-fi)**.
- Data yang tampil (nama, harga, nomor nota) adalah **contoh** dan mengikuti format nota `FL-YYMMDD-NNN`.

## Mengubah wireframe
Edit isi halaman di `_generator/wf.py` (bagian **ISI HALAMAN**), lalu jalankan:
```
python -I _generator/wf.py
```
Atau edit langsung di Figma setelah diimpor.
