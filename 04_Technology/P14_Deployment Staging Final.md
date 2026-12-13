P14 · Deployment Staging Final SiKlinik
Informasi	Keterangan
Tanggal	4 Desember 2026
Status	Deployment Staging Berhasil (Live)
Platform Hosting	Railway
Framework	Laravel (PHP 8.x)
Database	Railway MySQL
Dokumen Terkait	P13 – Hosting Options, P15 – TCO SiKlinik
Daftar Isi
Realisasi Deployment
Catatan Keputusan Teknis
Konfigurasi Environment Variables
Alur Proses Deployment (CI/CD)
Keamanan Jaringan (IP Plan)
Checklist Keamanan Staging
Risiko dan Mitigasi
Prosedur Rollback
1. Realisasi Deployment

Proses deployment tahap staging SiKlinik berhasil dilaksanakan pada 4 Desember 2026. Aplikasi telah tersedia secara publik dan dapat diakses melalui domain Railway.

URL Aplikasi:

https://siklinik-production-21881505.up.railway.app/

1.1 Infrastruktur Deployment
Komponen	Teknologi / Layanan	Keterangan
Application Hosting	Railway (PaaS)	Menjalankan aplikasi Laravel dengan PHP 8.x.
Web Server	Nginx	Menangani permintaan HTTP/HTTPS aplikasi.
Database	Railway MySQL	Database terkelola dalam ekosistem Railway.
SSL/TLS	Railway Auto-HTTPS	Menyediakan koneksi HTTPS secara otomatis.
Source Code	GitHub	Repository sebagai sumber kode aplikasi.
1.2 Gambaran Arsitektur

Alur komunikasi sistem staging SiKlinik:

text
          USER / BROWSER
                 |
                 | HTTPS (Port 443)
                 |
                 v
          RAILWAY DOMAIN
                 |
                 v
          LARAVEL APPLICATION
             (PHP + Nginx)
                 |
                 | Private Network
                 |
                 v
           RAILWAY MYSQL
              DATABASE


Pengguna mengakses aplikasi melalui domain publik Railway menggunakan HTTPS. Selanjutnya, aplikasi Laravel berkomunikasi dengan database MySQL melalui jaringan internal Railway.

2. Catatan Keputusan Teknis

Pada tahap perencanaan, tim mempertimbangkan beberapa alternatif infrastruktur, termasuk Vercel untuk aplikasi serta Neon atau Supabase untuk database.

Setelah mempertimbangkan kebutuhan teknis dan kemudahan pengelolaan, Railway dipilih sebagai platform deployment staging SiKlinik.

2.1 Pertimbangan Pemilihan Railway
Kompatibilitas Laravel

Railway mendukung deployment aplikasi berbasis PHP dan Laravel sehingga proses konfigurasi lingkungan aplikasi dapat dilakukan secara lebih sederhana.

Integrasi Database

Aplikasi Laravel dan MySQL dapat ditempatkan dalam satu ekosistem infrastruktur. Hal ini memudahkan komunikasi antarlayanan melalui jaringan privat.

Kemudahan Deployment

Railway menyediakan integrasi dengan GitHub sehingga perubahan kode dapat diproses melalui mekanisme deployment berbasis repository.

Pengelolaan Infrastruktur

Konfigurasi aplikasi, database, domain, dan environment variables dapat dikelola melalui satu dashboard.

2.2 Keputusan Akhir

Berdasarkan pertimbangan tersebut, Railway digunakan sebagai platform hosting untuk aplikasi Laravel dan database MySQL pada lingkungan staging SiKlinik.

3. Konfigurasi Environment Variables

Konfigurasi environment dilakukan melalui dashboard Railway pada menu Variables.

File .env tidak dimasukkan ke dalam repository GitHub untuk menghindari tereksposnya informasi sensitif seperti password database dan application key.

3.1 Konfigurasi Aplikasi
Variabel	Nilai / Keterangan
APP_ENV	production
APP_DEBUG	false
APP_KEY	Application key hasil generate Laravel
APP_URL	URL domain Railway SiKlinik
3.2 Konfigurasi Database
Variabel	Nilai / Keterangan
DB_CONNECTION	mysql
DB_HOST	mysql.railway.internal
DB_PORT	3306
DB_DATABASE	Nama database Railway
DB_USERNAME	Username database Railway
DB_PASSWORD	Password database Railway

Catatan Keamanan:

Kredensial database disimpan melalui Railway Variables.
File .env tidak diunggah ke GitHub.
APP_DEBUG=false digunakan untuk mencegah informasi error internal ditampilkan kepada pengguna.
APP_KEY harus menggunakan key yang valid dan konsisten untuk lingkungan deployment.
4. Alur Proses Deployment (CI/CD)

Deployment SiKlinik dilakukan melalui integrasi antara repository GitHub dan platform Railway.

4.1 Tahapan Deployment

1. Persiapan Database

Membuat service MySQL melalui dashboard Railway.
Mengambil informasi koneksi database.
Menyiapkan variabel koneksi database untuk aplikasi Laravel.

2. Integrasi Repository

Menghubungkan repository GitHub SiKlinik dengan Railway.
Memilih repository aplikasi yang akan di-deploy.
Memastikan Railway dapat membaca konfigurasi proyek Laravel melalui composer.json.

3. Konfigurasi Environment

Memasukkan variabel aplikasi melalui menu Variables.
Mengatur konfigurasi koneksi database.
Memastikan mode aplikasi menggunakan environment production.

4. Proses Deployment

Railway menjalankan proses build aplikasi.
Dependency PHP dipasang melalui Composer.
Aplikasi dipersiapkan untuk dijalankan pada lingkungan hosting.

5. Migrasi Database

Struktur database diperbarui menggunakan perintah:

bash
php artisan migrate --force


Perintah tersebut digunakan untuk menjalankan migrasi Laravel pada lingkungan production.

6. Aktivasi Domain

Mengaktifkan fitur Generate Domain pada Railway.
Memastikan domain publik berhasil dibuat.
Memastikan aplikasi dapat diakses menggunakan HTTPS.
5. Keamanan Jaringan (IP Plan)

Arsitektur deployment Railway memanfaatkan jaringan internal untuk komunikasi antara aplikasi dan database.

5.1 Kebijakan Akses Jaringan
Komponen	Akses	Keterangan
Pengguna	Public HTTPS	Mengakses aplikasi melalui domain Railway.
Laravel Application	Internal + Public	Menerima permintaan pengguna dan mengakses database.
MySQL Database	Private Network	Digunakan oleh aplikasi melalui jaringan internal.
5.2 Implementasi Keamanan
Private Network: Komunikasi aplikasi dengan database menggunakan jaringan internal Railway.
HTTPS: Akses pengguna ke aplikasi dilindungi menggunakan enkripsi SSL/TLS.
Database Isolation: Database tidak perlu dibuka untuk akses publik apabila seluruh kebutuhan koneksi dapat dipenuhi melalui jaringan internal.
Centralized Access: Pengguna berinteraksi dengan sistem melalui aplikasi Laravel, bukan mengakses database secara langsung.
6. Checklist Keamanan Staging

Berikut merupakan daftar pemeriksaan keamanan pada lingkungan staging SiKlinik.

Kontrol Keamanan	Status	Keterangan
HTTPS / SSL	✅ Aktif	Domain menggunakan HTTPS Railway.
Environment Variables	✅ Diterapkan	Kredensial disimpan melalui dashboard Railway.
Database Isolation	✅ Diterapkan	Database menggunakan jaringan internal.
Application Debug	✅ Nonaktif	APP_DEBUG=false.
Database Backup	⚠️ Manual	Backup dilakukan secara manual sebelum UAT.

Catatan: Backup database manual dilakukan menggunakan mysqldump sebelum pengujian UAT maupun perubahan data penting.

7. Risiko dan Mitigasi
Risiko	Dampak	Strategi Mitigasi
Cold Start	Aplikasi membutuhkan waktu untuk merespons setelah tidak aktif.	Melakukan pengujian dan membuka aplikasi sebelum demonstrasi.
Batas Kuota / Trial	Aplikasi berpotensi terganggu apabila kredit hosting habis.	Memantau penggunaan kredit dan menyiapkan paket hosting lanjutan.
Kehilangan Data	Data berisiko hilang apabila terjadi kegagalan tanpa backup.	Melakukan backup database secara berkala dan sebelum UAT.
Kegagalan Deployment	Aplikasi berpotensi mengalami error setelah pembaruan kode.	Menyediakan prosedur rollback melalui dashboard Railway.
8. Prosedur Rollback

Rollback merupakan prosedur pemulihan apabila deployment terbaru menyebabkan gangguan atau kesalahan pada aplikasi.

8.1 Langkah Pemulihan
Membuka dashboard Railway.
Memilih service aplikasi Laravel SiKlinik.
Membuka menu Deployments.
Memeriksa riwayat deployment sebelumnya.
Memilih deployment terakhir yang diketahui berjalan dengan baik.
Menggunakan opsi redeploy atau rollback yang tersedia sesuai kondisi deployment.
Memastikan aplikasi kembali dapat diakses melalui domain staging.
8.2 Verifikasi Setelah Rollback

Setelah proses pemulihan dilakukan, beberapa hal yang perlu diperiksa:

Halaman utama aplikasi dapat diakses.
Proses login berjalan normal.
Koneksi database berhasil.
Fitur utama aplikasi dapat digunakan.
Tidak terdapat error kritis pada aplikasi.

Catatan: Rollback kode aplikasi tidak otomatis mengembalikan perubahan struktur atau isi database. Apabila migrasi database menyebabkan masalah, pemulihan database harus ditangani secara terpisah menggunakan backup yang tersedia.

9. Kesimpulan

Deployment staging SiKlinik menggunakan Railway berhasil direalisasikan dengan mengintegrasikan aplikasi Laravel dan database MySQL dalam satu lingkungan hosting.

Implementasi ini menc
