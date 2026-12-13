# P14 · Deployment Staging Final SiKlinik

**Tanggal:** 4 Desember 2026  
**Status:** Deployment Staging Berhasil (Live)  
**Platform Hosting:** Railway  
**Framework:** Laravel  
**PHP Version:** 8.4.28  
**Database:** Railway MySQL  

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
