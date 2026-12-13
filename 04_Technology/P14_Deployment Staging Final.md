# P14 · Deployment Staging Final SiKlinik

**Tanggal:** 4 Desember 2026  
**Status:** Deployment Staging Berhasil (Live)  
**Platform Hosting:** Railway  
**Framework:** Laravel  
**PHP Version:** 8.4.28  
**Database:** Railway MySQL  
**Rujukan:** P13-Hosting-Options.md, P15-TCO-Siklinik.md

---

## 1. Realisasi Deployment (Staging Environment)

Proses *deployment* tahap staging SiKlinik berhasil dilaksanakan pada tanggal 4 Desember 2026. Aplikasi telah berhasil di-*hosting* pada platform Railway dan dapat diakses secara publik melalui domain berikut:

**URL Aplikasi:**

https://siklinik-production-21881505.up.railway.app/

### 1.1 Infrastruktur Deployment

| Komponen | Layanan / Teknologi | Keterangan |
|---|---|---|
| Aplikasi & Web Server | Railway (PaaS) | Menjalankan aplikasi Laravel dengan PHP 8.4.28 dan Nginx. |
| Framework | Laravel | Framework utama untuk pengembangan aplikasi SiKlinik. |
| Database | Railway MySQL (Managed) | Database terkelola yang terhubung melalui jaringan privat Railway. |
| Source Code | GitHub | Repository utama sebagai sumber kode aplikasi. |
| Keamanan (SSL) | Railway Auto-HTTPS | Menyediakan sertifikat SSL untuk domain `*.up.railway.app`. |

### 1.2 Arsitektur Deployment

Arsitektur staging SiKlinik menggunakan pemisahan antara aplikasi dan database. Pengguna mengakses aplikasi melalui domain publik Railway, sedangkan komunikasi antara Laravel dan MySQL berlangsung melalui jaringan internal.

```text
              USER / BROWSER
                    |
                HTTPS (443)
                    |
                    v
             RAILWAY DOMAIN
                    |
                    v
            LARAVEL APPLICATION
               (PHP 8.4.28)
                    |
              PRIVATE NETWORK
                    |
                    v
              RAILWAY MYSQL
                 DATABASE
```

Pendekatan ini memungkinkan database tidak perlu diekspos secara langsung ke internet publik.

---

## 2. Catatan Keputusan Teknis (Architecture Decision)

Pada tahap perencanaan, tim mempertimbangkan beberapa alternatif infrastruktur, termasuk Vercel untuk aplikasi serta Neon atau Supabase untuk database.

Setelah melakukan evaluasi terhadap kebutuhan teknologi dan kemudahan pengelolaan, Railway dipilih sebagai platform deployment staging SiKlinik.

### 2.1 Pertimbangan Pemilihan Railway

1. **Dukungan Laravel dan PHP**

   Railway mendukung aplikasi berbasis PHP sehingga proses deployment Laravel dapat dilakukan melalui konfigurasi runtime maupun Docker sesuai kebutuhan proyek.

2. **Integrasi Database**

   Aplikasi Laravel dan database MySQL dapat ditempatkan dalam satu ekosistem Railway. Komunikasi antarlayanan dapat dilakukan melalui jaringan privat sehingga tidak memerlukan koneksi database melalui internet publik.

3. **Kemudahan Deployment**

   Railway menyediakan integrasi dengan GitHub yang memungkinkan proses deployment dilakukan berdasarkan perubahan pada repository aplikasi.

4. **Pengelolaan Infrastruktur**

   Konfigurasi aplikasi, database, domain, dan environment variables dapat dikelola melalui satu dashboard sehingga mempermudah pemantauan dan pemeliharaan sistem.

### 2.2 Keputusan Akhir

Berdasarkan pertimbangan tersebut, Railway ditetapkan sebagai platform hosting untuk aplikasi Laravel dengan PHP 8.4.28 dan database MySQL pada lingkungan staging SiKlinik.

---

## 3. Konfigurasi Environment Variables

Konfigurasi lingkungan aplikasi dilakukan melalui dashboard Railway pada menu **Variables**.

Sesuai praktik keamanan, file `.env` asli tidak diunggah ke GitHub. Seluruh informasi konfigurasi, terutama kredensial database dan application key, disimpan melalui environment variables pada platform hosting.

### 3.1 Konfigurasi Aplikasi

| Variabel | Nilai / Keterangan |
|---|---|
| `APP_ENV` | `production` |
| `APP_DEBUG` | `false` |
| `APP_KEY` | Application key hasil generate Laravel (`base64:...`) |
| `APP_URL` | `https://siklinik-production-21881505.up.railway.app` |

### 3.2 Konfigurasi Database

| Variabel | Nilai / Keterangan |
|---|---|
| `DB_CONNECTION` | `mysql` |
| `DB_HOST` | `mysql.railway.internal` |
| `DB_PORT` | `3306` |
| `DB_DATABASE` | Nama database dari Railway |
| `DB_USERNAME` | Username database Railway |
| `DB_PASSWORD` | Password database Railway |

### 3.3 Catatan Keamanan Konfigurasi

- File `.env` tidak dimasukkan ke repository GitHub.
- Kredensial database disimpan melalui Railway Variables.
- `APP_DEBUG=false` digunakan untuk mencegah informasi error internal terekspos kepada pengguna.
- `APP_KEY` dihasilkan menggunakan perintah `php artisan key:generate`.
- Informasi kredensial database tidak dicantumkan secara langsung dalam dokumentasi publik.

---

## 4. Alur Proses Deployment (CI/CD)

Deployment SiKlinik dilakukan melalui integrasi repository GitHub dengan platform Railway. Proses ini memungkinkan perubahan kode aplikasi diproses melalui mekanisme deployment berbasis repository.

### 4.1 Tahapan Deployment

**1. Database Setup**

- Membuat service MySQL melalui dashboard Railway.
- Mengambil informasi koneksi database dari konfigurasi service.
- Menyiapkan kredensial database untuk kebutuhan aplikasi Laravel.

**2. Aplikasi Setup**

- Menghubungkan repository GitHub SiKlinik ke Railway.
- Memilih repository aplikasi yang akan di-deploy.
- Memastikan Railway dapat membaca konfigurasi proyek melalui file `composer.json`.
- Menjalankan proses instalasi dependency aplikasi.

**3. Environment Configuration**

- Memasukkan variabel aplikasi melalui menu Variables.
- Mengatur konfigurasi koneksi database.
- Memastikan konfigurasi production telah diterapkan.
- Memastikan runtime menggunakan PHP 8.4.28.

**4. Database Migration**

Struktur database diperbarui menggunakan perintah Artisan Laravel:

```bash
php artisan migrate --force
```

Perintah tersebut digunakan untuk menjalankan migrasi database pada lingkungan production.

**5. Generate Domain**

- Mengaktifkan fitur Generate Domain pada Railway.
- Memastikan domain publik berhasil dibuat.
- Memastikan aplikasi dapat diakses menggunakan protokol HTTPS.

### 4.2 Mekanisme Pembaruan Aplikasi

Setiap perubahan kode yang dikirim ke repository GitHub dapat diproses melalui mekanisme deployment Railway sesuai konfigurasi branch dan trigger deployment yang digunakan.

Dengan mekanisme ini, pembaruan aplikasi staging dapat dilakukan tanpa harus melakukan instalasi server secara manual.

---

## 5. Keamanan Jaringan (IP Plan)

Infrastruktur Railway menerapkan pemisahan akses antara pengguna publik dan layanan internal aplikasi.

Database MySQL ditempatkan dalam jaringan privat sehingga komunikasi database dilakukan oleh layanan aplikasi yang memiliki akses ke jaringan tersebut.

### 5.1 Kebijakan Akses Jaringan

| Komponen | Jenis Akses | Keterangan |
|---|---|---|
| Pengguna / Browser | Public HTTPS | Mengakses aplikasi melalui domain Railway pada port 443. |
| Laravel Application | Public + Private | Menerima permintaan pengguna dan berkomunikasi dengan database. |
| MySQL Database | Private Network | Digunakan oleh aplikasi Laravel melalui jaringan internal. |

### 5.2 Implementasi Keamanan

- **Private Network:** Komunikasi aplikasi dengan database menggunakan jaringan internal Railway.
- **HTTPS:** Seluruh akses pengguna ke aplikasi menggunakan koneksi terenkripsi.
- **Database Isolation:** Database tidak diekspos melalui alamat publik untuk kebutuhan koneksi aplikasi.
- **Centralized Access:** Pengguna berinteraksi dengan sistem melalui aplikasi Laravel dan tidak mengakses database secara langsung.

---

## 6. Checklist Keamanan Staging

Berikut merupakan hasil pemeriksaan konfigurasi keamanan pada lingkungan staging SiKlinik.

| Kontrol Keamanan | Status | Keterangan |
|---|---|---|
| Enkripsi Data (HTTPS) | ✅ Aktif | SSL tersedia melalui domain Railway. |
| Manajemen Rahasia (`.env`) | ✅ Diterapkan | Kredensial disimpan melalui Railway Variables. |
| Isolasi Database | ✅ Diterapkan | Database menggunakan jaringan internal Railway. |
| Mode Debug | ✅ Nonaktif | `APP_DEBUG=false` untuk mencegah kebocoran informasi sistem. |
| Backup Database | ⚠️ Manual | Backup dilakukan secara manual sebelum UAT. |

**Catatan Backup:**

Backup database dilakukan secara manual menggunakan `mysqldump` sebelum pengujian UAT maupun perubahan data penting. Mekanisme backup otomatis perlu dipertimbangkan untuk tahap produksi.

---

## 7. Risiko dan Mitigasi

Selama penggunaan lingkungan staging, terdapat beberapa risiko infrastruktur yang perlu diperhatikan agar proses demonstrasi dan pengujian aplikasi dapat berjalan dengan baik.

| Risiko | Dampak | Strategi Mitigasi |
|---|---|---|
| Cold Start | Aplikasi membutuhkan waktu untuk memberikan respons setelah periode tidak aktif. | Membuka dan menguji URL aplikasi sebelum demonstrasi. |
| Batas Kuota / Trial | Aplikasi berpotensi terganggu apabila kredit atau kuota hosting habis. | Memantau penggunaan kredit dan menyiapkan alternatif paket hosting. |
| Kehilangan Data | Data berisiko hilang apabila terjadi kegagalan tanpa backup. | Melakukan backup database secara manual sebelum UAT. |
| Kegagalan Deployment | Pembaruan kode dapat menyebabkan aplikasi mengalami error. | Menyiapkan prosedur rollback melalui dashboard Railway. |
| Kesalahan Konfigurasi | Aplikasi atau koneksi database tidak berjalan sesuai kebutuhan. | Memeriksa environment variables dan konfigurasi service setelah deployment. |

### 7.1 Mitigasi Operasional

Untuk meminimalkan gangguan selama penggunaan staging, beberapa langkah operasional yang diterapkan meliputi:

1. Melakukan pengecekan URL aplikasi sebelum presentasi atau demonstrasi.
2. Memastikan koneksi database berjalan normal.
3. Melakukan backup database sebelum pengujian penting.
4. Memeriksa status deployment setelah pembaruan kode.
5. Memantau penggunaan resource dan kredit hosting melalui dashboard Railway.

---

## 8. Prosedur Rollback (Pemulihan Sistem)

Rollback merupakan prosedur pemulihan apabila deployment terbaru menyebabkan gangguan atau kesalahan pada aplikasi.

### 8.1 Langkah Pemulihan

Apabila terjadi kegagalan setelah pembaruan kode, prosedur pemulihan dilakukan melalui dashboard Railway.

1. Membuka dashboard Railway.
2. Memilih service aplikasi Laravel SiKlinik.
3. Membuka tab **Deployments**.
4. Memeriksa riwayat deployment sebelumnya.
5. Memilih deployment terakhir yang diketahui berjalan dengan baik.
6. Menggunakan opsi rollback atau redeploy sesuai fitur yang tersedia.
7. Memastikan aplikasi kembali dapat diakses melalui domain staging.

### 8.2 Verifikasi Setelah Rollback

Setelah proses pemulihan selesai, dilakukan pemeriksaan terhadap beberapa fungsi utama aplikasi:

- [ ] Halaman utama aplikasi dapat diakses.
- [ ] Proses login berjalan normal.
- [ ] Koneksi database berhasil.
- [ ] Fitur utama aplikasi dapat digunakan.
- [ ] Tidak terdapat error kritis pada aplikasi.

**Catatan:** Rollback kode aplikasi tidak secara otomatis mengembalikan perubahan struktur maupun isi database. Apabila terjadi masalah akibat migrasi database, pemulihan database harus dilakukan secara terpisah menggunakan backup yang tersedia.

---

## 9. Kesimpulan

Deployment staging SiKlinik menggunakan Railway berhasil direalisasikan dengan mengintegrasikan aplikasi Laravel berbasis PHP 8.4.28 dan database MySQL dalam satu lingkungan hosting.

Implementasi mencakup konfigurasi environment variables, integrasi repository GitHub, penggunaan jaringan privat untuk komunikasi database, serta aktivasi akses HTTPS melalui domain Railway.

Dengan tersedianya lingkungan staging, aplikasi SiKlinik telah memiliki infrastruktur yang dapat digunakan untuk mendukung pengujian fungsional, evaluasi sistem, demonstrasi produk, dan User Acceptance Testing (UAT).

Penggunaan Railway juga memberikan kemudahan dalam pengelolaan deployment serta membuka peluang pengembangan infrastruktur menuju tahap produksi sesuai kebutuhan dan pertumbuhan aplikasi.

---

## 10. Referensi Teknis

1. **Railway Documentation**  
   https://docs.railway.com/

2. **Railway Pricing**  
   https://railway.com/pricing

3. **Railway MySQL Database**  
   https://docs.railway.com/guides/databases

4. **Laravel Deployment Documentation**  
   https://laravel.com/docs/deployment

5. **Laravel Environment Configuration**  
   https://laravel.com/docs/configuration

6. **GitHub Documentation**  
   https://docs.github.com/

7. **PHP Documentation**  
   https://www.php.net/releases/8_4_28.php

---

**Dokumen:** P14 - Deployment Staging Final SiKlinik  
**Status:** Deployment Staging Berhasil (Live)  
**Versi:** 1.0  
**PHP Version:** 8.4.28  
**Platform:** Railway
