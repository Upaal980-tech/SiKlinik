# HOSTING DAN DEPLOYMENT SIKLINIK

**Deliverable:** PR14-08, PR14-09, PR15-DevOps
**Pemilik:** Gerald Andrew Senjaya (Network / DevOps)
**Status:** Final untuk tahap staging P14–P15. Belum final untuk produksi penuh.
**Tanggal:** 4 Desember 2026

## 1. Keputusan

Tahap awal memakai stack gratis/hemat berbasis Railway:

| Komponen | Pilihan awal | Biaya |
|---|---|---:|
| Aplikasi Laravel (PHP 8.x) | Railway Trial / Hobby | 0 dolar AS (kredit awal $5) |
| Database MySQL | Railway Managed MySQL | 0 dolar AS (masuk kuota kredit) |
| DNS dan TLS | Cloudflare Free / Railway Auto-HTTPS | 0 dolar AS |
| Backup otomatis | GitHub Actions (`mysqldump`) | 0 dolar AS |
| Object Storage Backup | Cloudflare R2 Free | 0 dolar AS |
| Notifikasi WhatsApp | Fonnte Free / Lite | 0 – Rp25.000 |

Railway dipilih karena mendukung *runtime* PHP/Laravel dan MySQL secara *native* dalam satu ekosistem. Vercel tidak dipakai karena tidak menyediakan MySQL bawaan dan membutuhkan konfigurasi Docker khusus untuk Laravel.

## 2. Dua opsi biaya

### Opsi 1: Gratis awal, untuk development dan UAT internal

| Layanan | Paket | Biaya |
|---|---|---:|
| Railway App + MySQL | Trial / Hobby | 0 dolar AS (kredit $5) |
| Cloudflare | Free | 0 |
| GitHub Actions Backup | Free tier | 0 |
| Cloudflare R2 | Free (10 GB) | 0 |
| Fonnte | Free | 0 |

Konsekuensi:

- Kredit gratis Railway ($5) terbatas pada masa awal/trial.
- Paket gratis Railway membatasi RAM, CPU, dan volume database.
- Database MySQL berjalan di *Private Network* (`mysql.railway.internal`), tidak punya IP publik.
- Tidak ada *Automated Daily Backup* bawaan pada paket dasar; backup dilakukan via GitHub Actions.
- Cocok untuk *staging*, demo internal, dan uji alur.
- Tidak cocok untuk data pasien nyata tanpa backup dan kontrol akses yang memadai.

### Opsi 2: Siap UAT dan Demo Day (P15–P16)

| Layanan | Paket | Biaya |
|---|---|---:|
| Railway App + MySQL | Railway Pro | 20 dolar AS/bulan (termasuk kredit penggunaan) |
| Domain | `.com` (Rumahweb) | Sekitar Rp225.000/tahun |
| Cloudflare | Free | 0 |
| Cloudflare R2 | Free (5–10 GB) | 0 |
| Fonnte | Lite | Rp25.000/bulan |
| GitHub Actions / Monitoring | UptimeRobot Free | 0 |

Perkiraan tetap: **sekitar 20 dolar AS per bulan** sebelum domain dan WA API (setara ±Rp368.200/bulan dengan kurs Rp18.410/USD; dengan kontingensi 20% sekitar Rp494.340/bulan).

Kelebihan:

- Aplikasi dan database tidak terkena batas trial.
- Dukungan *usage-based* untuk RAM, CPU, dan volume.
- Lebih aman dan stabil untuk UAT serta Demo Day.
- Siap dimigrasikan ke database eksternal (Aiven/PlanetScale) bila trafik meningkat.

## 3. Biaya Variabel dan Layanan Pendukung

Komponen biaya variabel utama pada SiKlinik:

| Komponen | Dasar Perhitungan | Estimasi |
|---|---|---:|
| Railway usage di atas kredit | RAM ~$10/GB/bulan, CPU ~$20/vCPU/bulan, volume ~$0,15/GB/bulan | ±$0–15/bulan |
| Domain `.com` | Amortisasi tahunan | ±Rp18.750/bulan |
| Fonnte Lite (WA API) | Paket pesan | Rp25.000/bulan |
| Cloudflare R2 | Dalam kuota gratis (<10 GB) | Rp0 |

Jika penggunaan Railway melebihi kredit $20 pada paket Pro, kelebihan ditagih sesuai *usage*. Karena itu *billing alerts* dan *spend cap* wajib diaktifkan.

## 4. Catatan Kompatibilitas: Railway vs Vercel

- **Mengapa bukan Vercel?** Vercel tidak menyediakan *runtime* PHP/Laravel *native* dan tidak punya MySQL bawaan. Laravel membutuhkan proses PHP persisten, session, storage, queue, dan koneksi database yang tidak cocok dengan model *serverless function* Vercel.
- **Mengapa bukan SQLite?** SQLite tidak cocok untuk multi-tenant SaaS dengan akses bersamaan dari beberapa klinik.
- **Akses database:** Untuk aplikasi di Railway, koneksi memakai `mysql.railway.internal`. Untuk GitHub Actions (berjalan di luar Railway), diperlukan **Public Networking / TCP Proxy** dari Railway agar `mysqldump` bisa terhubung.
- **Keamanan kredensial:** `DB_PASSWORD`, `APP_KEY`, dan secret lain hanya disimpan di Railway Variables dan GitHub Secrets; tidak pernah masuk repository.

## 5. Topologi

```text
Browser Klinik (LAN 192.168.10.0/24)
  -> HTTPS (Port 443)
  -> Cloudflare / Railway Edge (TLS)
  -> Railway Web Service: Nginx + Laravel (PHP 8.x)
  -> Railway Private Network: MySQL (mysql.railway.internal:3306)
  -> Cloudflare R2 / GitHub Actions Artifact (Backup Harian)
  -> Fonnte API (Notifikasi WA)
  -> UptimeRobot (Monitoring)
