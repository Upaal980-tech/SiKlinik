# SiKlinik (Klinik Digital)

Aplikasi sistem informasi klinik. Backend Laravel, database MySQL, frontend HTML/CSS/JavaScript.

## Menjalankan di lokal

Kebutuhan: PHP 8.3+, Composer, MySQL (XAMPP).

1. Buat database MySQL bernama `siklinik`.
2. Salin `.env.example` menjadi `.env`, lalu sesuaikan bagian `DB_`.
3. Jalankan perintah berikut:

```bash
composer install
php artisan key:generate
php artisan migrate
php artisan serve
```

4. Buka http://127.0.0.1:8000

## Akun demo

Kode klinik `terpadu`, username `pendaftaran`, password `siklinik123`, kode MFA `123456`.

## Catatan

Versi awal memakai Node.js + PostgreSQL (disimpan di folder `legacy`). Versi tersebut
digantikan oleh Laravel + MySQL sesuai ketentuan tugas.