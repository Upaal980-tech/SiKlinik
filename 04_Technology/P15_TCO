
# P15 · Estimasi Biaya Infrastruktur 12 Bulan (TCO) SiKlinik

**Tanggal:** 4 Desember 2026  
**Mata uang:** USD & IDR  
**Kurs asumsi:** Rp18.410/USD  
**Periode estimasi:** 12 bulan  
**Sumber harga:** Vercel, Neon, Supabase, Cloudflare, Fonnte, dan Rumahweb. Diakses 4 Desember 2026.

---

## 1. Asumsi Pemakaian & Konteks Bisnis

SiKlinik merupakan produk inisiatif startup berbasis *Software as a Service* (SaaS) yang dikembangkan untuk membantu digitalisasi operasional Klinik Pratama, meliputi pengelolaan pasien, antrean, rekam medis, dan administrasi klinik.

Dalam skenario bisnis ini, **Klinik Pratama Sehat Sentosa** diposisikan sebagai *Persona* atau representasi calon pengguna pertama (*Pilot Project*) untuk kebutuhan simulasi bisnis dan demonstrasi produk, bukan sebagai mitra atau klien yang telah memiliki kontrak kerja sama.

Estimasi infrastruktur disusun berdasarkan target penggunaan awal dan kemungkinan pertumbuhan jumlah klinik.

### 1.1 Asumsi Penggunaan

| Variabel | Nilai |
|---|---:|
| Target Klinik (Pilot & Early Adopters) | 1–10 Klinik |
| Kunjungan pasien per bulan (per klinik) | ±500 Pasien |
| Total kunjungan pasien (10 klinik) | ±5.000 Pasien/bulan |
| Transaksi database (rekam medis, antrean, administrasi) | ±5.000 baris/bulan/klinik |
| Pengguna dashboard (Dokter, Kasir, Admin) | 3–5 pengguna/klinik |
| Estimasi penyimpanan database | < 2 GB |
| Egress / Bandwidth | < 50 GB/bulan |

### 1.2 Asumsi Infrastruktur

Arsitektur infrastruktur SiKlinik menggunakan pendekatan aplikasi dan database terpisah (*decoupled architecture*).

| Komponen | Teknologi |
|---|---|
| Aplikasi | Laravel |
| Deployment / Hosting | Vercel |
| Database utama | Neon PostgreSQL |
| Alternatif database | Supabase PostgreSQL |
| Domain | .com / .id |
| Backup Object Storage | Cloudflare R2 |
| Notifikasi WhatsApp | Fonnte |
| CDN, DNS, dan SSL | Cloudflare |
| Monitoring | UptimeRobot |

**Catatan teknis:** Deployment Laravel pada Vercel memerlukan konfigurasi PHP runtime atau container yang sesuai. Runtime PHP komunitas bukan runtime resmi yang didukung langsung oleh Vercel. Karena itu, kelayakan deployment harus diuji terlebih dahulu sebelum digunakan sebagai infrastruktur produksi.

---

## 2. Skenario A · Akademik / Gratis (Fase UAT P15)

Skenario ini digunakan untuk pengembangan, demonstrasi akademik, dan *User Acceptance Test* (UAT) internal. Seluruh layanan menggunakan paket gratis dengan batas penggunaan masing-masing penyedia.

| Komponen | Paket | Biaya/bulan | Catatan |
|---|---|---:|---|
| Aplikasi | Vercel Hobby | $0 | Untuk penggunaan personal/nonkomersial. |
| Database | Neon Free | $0 | PostgreSQL dengan kuota compute dan storage terbatas. |
| Domain | `*.vercel.app` | $0 | Menggunakan subdomain gratis. |
| SSL/HTTPS | Vercel / Cloudflare | $0 | Sertifikat SSL tersedia otomatis. |
| Backup Storage | Cloudflare R2 Free | $0 | Dalam batas kuota gratis. |
| WA API | Fonnte Free | $0 | Mengikuti kuota paket gratis yang berlaku. |
| **TOTAL** | | **$0** | |

### Risiko Skenario A

- Paket Vercel Hobby hanya diperuntukkan bagi penggunaan personal dan nonkomersial.
- Database gratis memiliki batas compute, penyimpanan, dan penggunaan.
- Neon dapat melakukan *scale-to-zero* ketika tidak aktif.
- Backup dan pemulihan data memiliki keterbatasan sesuai layanan yang digunakan.
- Kuota WhatsApp API terbatas.
- Tidak disarankan untuk menyimpan data pasien produksi tanpa pengamanan, kontrol akses, dan mekanisme backup yang memadai.

**Kesimpulan:** Skenario A cukup untuk demonstrasi akademik dan pengujian awal, tetapi bukan pilihan untuk operasional komersial.

---

## 3. Skenario B · Produksi Awal (Rekomendasi)

Skenario ini merupakan estimasi infrastruktur ketika SiKlinik mulai dipersiapkan untuk penggunaan komersial.

Untuk tahap ini, digunakan Vercel Pro sebagai layanan deployment dan database eksternal yang memiliki kapasitas serta fitur lebih memadai.

Terdapat dua alternatif database yang dapat digunakan, yaitu Neon Launch dan Supabase Pro.

### 3.1 Opsi 1 · Hemat (Vercel + Neon Launch)

| Komponen | Paket | Biaya/bulan (USD) | Biaya/bulan (IDR) | Biaya/tahun (IDR) |
|---|---|---:|---:|---:|
| Aplikasi | Vercel Pro | $20 | Rp368.200 | Rp4.418.400 |
| Database | Neon Launch | ±$11,30 | ±Rp208.033 | ±Rp2.496.396 |
| Domain | .com (Rumahweb) | - | Rp18.750 | Rp225.000 |
| Backup Storage | Cloudflare R2 (5 GB) | $0 | Rp0 | Rp0 |
| WA API | Fonnte Lite | - | Rp25.000 | Rp300.000 |
| CDN/WAF & SSL | Cloudflare Free | $0 | Rp0 | Rp0 |
| **TOTAL** | | **±$33,68** | **Rp619.983** | **Rp7.439.796** |
| **Kontingensi 20%** | | | **Rp123.997** | **Rp1.487.959** |
| **TOTAL + KONTINGENSI** | | | **±Rp743.980** | **±Rp8.927.755** |

**Asumsi perhitungan Neon:**

- Compute: 100 CU-hours/bulan.
- Tarif compute: $0,106/CU-hour.
- Storage: 2 GB.
- Tarif storage: $0,35/GB-bulan.

Perhitungan:

- Compute: 100 × $0,106 = $10,60.
- Storage: 2 × $0,35 = $0,70.
- Total database: $11,30/bulan.

Biaya aktual Neon dapat berubah mengikuti pemakaian compute, storage, dan konfigurasi database.

Cloudflare R2 diasumsikan masih berada dalam kuota gratis, yaitu hingga 10 GB penyimpanan standar dan batas operasi gratis yang berlaku. Backup harus dikonfigurasi secara terpisah agar benar-benar berjalan.

### 3.2 Opsi 2 · Premium (Vercel + Supabase Pro)

| Komponen | Paket | Biaya/bulan (USD) | Biaya/bulan (IDR) | Biaya/tahun (IDR) |
|---|---|---:|---:|---:|
| Aplikasi | Vercel Pro | $20 | Rp368.200 | Rp4.418.400 |
| Database | Supabase Pro | $25 | Rp460.250 | Rp5.523.000 |
| Domain | .com (Rumahweb) | - | Rp18.750 | Rp225.000 |
| Backup Database | Supabase Pro | Termasuk | Rp0 | Rp0 |
| WA API | Fonnte Lite | - | Rp25.000 | Rp300.000 |
| CDN/WAF & SSL | Cloudflare Free | $0 | Rp0 | Rp0 |
| **TOTAL** | | **±$47,38** | **Rp872.200** | **Rp10.466.400** |
| **Kontingensi 20%** | | | **Rp174.440** | **Rp2.093.280** |
| **TOTAL + KONTINGENSI** | | | **Rp1.046.640** | **Rp12.559.680** |

Supabase Pro menyediakan kapasitas database yang lebih besar dan backup harian dengan retensi 7 hari.

### 3.3 Analisis Bisnis (Untuk Investor)

Berdasarkan kedua alternatif infrastruktur tersebut, Opsi 1 (Vercel + Neon) menjadi pilihan yang lebih ekonomis untuk tahap produksi awal SiKlinik.

Dengan memasukkan kontingensi sebesar 20%, estimasi kebutuhan anggaran infrastruktur mencapai sekitar **Rp743.980 per bulan atau Rp8.927.755 per tahun**.

Jika SiKlinik menetapkan harga lisensi sebesar **Rp1.500.000 per bulan untuk setiap klinik**, simulasi pendapatan dan biaya infrastruktur adalah sebagai berikut:

| Indikator | Nilai |
|---|---:|
| Harga lisensi per klinik/bulan | Rp1.500.000 |
| Estimasi biaya infrastruktur/bulan (dengan kontingensi) | Rp743.980 |
| Pendapatan dari 1 klinik | Rp1.500.000 |
| Sisa setelah biaya infrastruktur | Rp756.020 |
| Pendapatan dari 10 klinik | Rp15.000.000 |
| Sisa setelah biaya infrastruktur | Rp14.256.020 |

**Analisis BEP:**

Secara sederhana, satu klinik berlangganan sudah dapat menutupi estimasi biaya infrastruktur bulanan pada Opsi 1.

Namun, perhitungan tersebut merupakan BEP berdasarkan biaya infrastruktur saja (*infrastructure-only break-even*), bukan BEP keseluruhan perusahaan.

Biaya pengembangan, gaji tim, pemasaran, administrasi, pajak, dan biaya operasional lainnya tetap harus diperhitungkan untuk menentukan profitabilitas bisnis secara keseluruhan.

---

## 4. Skenario C · Tumbuh (Scale-Up: >10 Klinik)

Ketika SiKlinik telah digunakan oleh lebih dari 10 klinik, kebutuhan infrastruktur diperkirakan meningkat seiring bertambahnya jumlah pengguna, transaksi database, penyimpanan, dan aktivitas aplikasi.

Pada tahap ini, peningkatan kapasitas dilakukan secara bertahap berdasarkan pemakaian aktual.

### 4.1 Estimasi Biaya Scale-Up

| Komponen | Paket | Biaya/bulan (USD) | Biaya/bulan (IDR) |
|---|---|---:|---:|
| Aplikasi | Vercel Pro + estimasi tambahan usage | ±$30 | ±Rp552.300 |
| Database | Neon Scale / penggunaan lebih tinggi | ±$40 | ±Rp736.400 |
| Backup Storage | Cloudflare R2 (sesuai kuota gratis) | $0 | Rp0 |
| WA API | Fonnte Regular | - | Rp66.000 |
| Domain | .com | - | Rp18.750 |
| Monitoring | UptimeRobot Free | $0 | Rp0 |
| CDN/WAF & SSL | Cloudflare Free | $0 | Rp0 |
| **TOTAL** | | **±$74,60** | **Rp1.373.450** |
| **Kontingensi 20%** | | | **Rp274.690** |
| **TOTAL + KONTINGENSI** | | | **±Rp1.648.140** |

**Catatan asumsi:**

- Vercel menggunakan estimasi $20 biaya paket dasar dan $10 tambahan penggunaan.
- Database Neon menggunakan anggaran estimasi $40 per bulan.
- Fonnte Regular menggunakan estimasi biaya Rp66.000/bulan.
- Penyimpanan backup diasumsikan masih dalam kuota gratis Cloudflare R2.
- Monitoring menggunakan layanan gratis.
- Angka scale-up merupakan proyeksi anggaran, bukan penawaran harga tetap dari penyedia layanan.

**Kesimpulan:** Skenario C memberikan ruang pertumbuhan infrastruktur dengan pendekatan penggunaan sumber daya sesuai kebutuhan. Upgrade kapasitas database, aplikasi, dan layanan pendukung dilakukan ketika penggunaan aktual mulai mendekati batas kapasitas sebelumnya.

---

## 5. Biaya yang Tidak Termasuk

Estimasi TCO ini berfokus pada biaya infrastruktur dan layanan pendukung aplikasi.

Beberapa komponen biaya berikut belum dimasukkan:

- Biaya pengembangan aplikasi dan honor tim (Programmer, UI/UX, Network/DevOps).
- Biaya UAT, demonstrasi, dan perjalanan.
- Pajak, PPN, dan biaya transaksi Payment Gateway.
- Biaya hukum, akuntansi, dan sertifikasi kepatuhan UU Pelindungan Data Pribadi (UU PDP).
- Biaya desain, konten, dan pemasaran.
- Biaya tambahan akibat peningkatan trafik di luar asumsi penggunaan.
- Biaya infrastruktur alternatif apabila deployment Laravel tidak dapat berjalan sesuai konfigurasi yang direncanakan di Vercel.
- Biaya pemulihan bencana dan penyimpanan backup tambahan di luar kuota yang diasumsikan.

---

## 6. Rekomendasi & Rencana Tindak Lanjut

Berdasarkan perbandingan biaya dan kebutuhan infrastruktur, berikut rekomendasi implementasi SiKlinik:

1. **Fase Akademik (P15):** Menggunakan Skenario A untuk pengembangan, demonstrasi, dan UAT internal. Penggunaan layanan gratis dibatasi untuk kebutuhan nonkomersial.

2. **Persiapan Produksi (P16):** Beralih ke Skenario B Opsi 1 (Vercel Pro + Neon Launch) setelah pengujian kompatibilitas deployment Laravel berhasil. Alternatif Supabase Pro dapat dipilih jika dibutuhkan pengelolaan database dan backup yang lebih terintegrasi.

3. **Validasi Deployment:** Melakukan pengujian Laravel pada lingkungan Vercel, termasuk routing, PHP runtime, session, file storage, queue, dan scheduled task. Jika tidak memenuhi kebutuhan, gunakan hosting PHP yang mendukung Laravel secara native.

4. **Keamanan Database:** Mengaktifkan backup otomatis, membatasi hak akses database, menerapkan enkripsi koneksi, dan menguji prosedur pemulihan data secara berkala.

5. **Kontrol Biaya:** Mengaktifkan spend management atau billing alerts pada Vercel dan Neon serta memantau pemakaian database untuk mencegah biaya tidak terduga.

6. **Monitoring Infrastruktur:** Memasang UptimeRobot untuk memantau ketersediaan aplikasi dan layanan utama. Menambahkan sistem pencatatan error untuk membantu tim Network/DevOps melakukan penanganan gangguan.

7. **Fase Scale-Up:** Menerapkan Skenario C setelah terdapat pertumbuhan pengguna dan kebutuhan infrastruktur yang dapat diukur, bukan hanya berdasarkan perkiraan jumlah klinik.

---

## 7. Sumber Referensi

Seluruh referensi digunakan sebagai dasar estimasi biaya dan pertimbangan teknis infrastruktur.

1. **Vercel Pricing**  
   https://vercel.com/pricing  
   Referensi paket Hobby dan Pro, biaya dasar, serta fitur pengelolaan penggunaan.

2. **Vercel Terms of Service**  
   https://vercel.com/legal/terms  
   Referensi ketentuan penggunaan paket Hobby untuk keperluan personal dan nonkomersial.

3. **Neon Pricing & Plans**  
   https://neon.com/docs/introduction/plans  
   Referensi paket Free, Launch, Scale, compute, storage, dan penggunaan database.

4. **Neon Compute Pricing Update**  
   https://neon.com/blog/major-compute-price-reduction-on-neon  
   Referensi perubahan tarif compute Neon.

5. **Supabase Pricing**  
   https://supabase.com/pricing  
   Referensi paket Free dan Pro, kapasitas database, egress, serta backup harian.

6. **Cloudflare R2 Pricing**  
   https://developers.cloudflare.com/r2/pricing/  
   Referensi biaya penyimpanan objek, operasi baca/tulis, kuota gratis, dan egress.

7. **Fonnte Pricing**  
   https://fonnte.com/  
   Referensi paket dan layanan WhatsApp API.

8. **Rumahweb Domain Pricing**  
   https://www.rumahweb.com/  
   Referensi estimasi biaya domain .com. Asumsi menggunakan Rp225.000/tahun berdasarkan estimasi dalam dokumen ini.

9. **Vercel PHP Runtime (Community)**  
   https://github.com/vercel-community/php  
   Referensi kompatibilitas PHP dan Laravel melalui runtime komunitas serta keterbatasan dukungan resminya.

10. **Laravel Deployment Documentation**  
    https://laravel.com/docs/deployment  
    Referensi persyaratan teknis dan konfigurasi deployment aplikasi Laravel.

11. **UptimeRobot**  
    https://uptimerobot.com/  
    Referensi layanan monitoring ketersediaan aplikasi.

---

## 8. Catatan Perhitungan

1. Kurs USD/IDR menggunakan asumsi tetap Rp18.410/USD untuk seluruh periode estimasi, bukan proyeksi kurs masa depan.
2. Biaya tahunan dihitung menggunakan estimasi biaya bulanan dikalikan 12 bulan.
3. Biaya domain dihitung menggunakan metode amortisasi bulanan dari harga tahunan.
4. Kontingensi sebesar 20% digunakan sebagai cadangan anggaran untuk mengantisipasi perubahan harga dan pemakaian layanan.
5. Biaya Neon Launch dan Neon Scale bersifat usage-based, sehingga dapat berubah mengikuti penggunaan compute dan storage.
6. Harga layanan dapat berubah sewaktu-waktu mengikuti kebijakan penyedia layanan.
7. Estimasi belum memasukkan pajak, biaya transaksi, dan pengeluaran operasional non-infrastruktur.

**Kesimpulan Akhir:**

Berdasarkan estimasi Total Cost of Ownership (TCO) selama 12 bulan, SiKlinik dapat memulai pengembangan menggunakan infrastruktur gratis untuk kebutuhan akademik dan UAT, kemudian beralih ke infrastruktur berbayar ketika memasuki tahap produksi.

Opsi Vercel Pro dan Neon Launch dipilih sebagai alternatif produksi awal karena memberikan fleksibilitas penggunaan sumber daya dengan estimasi anggaran sekitar **Rp8,93 juta per tahun termasuk kontingensi 20%**.

Dengan pendekatan tersebut, SiKlinik memiliki perencanaan biaya infrastruktur yang terukur, dapat dikembangkan secara bertahap, dan memiliki dasar perhitungan yang lebih jelas untuk kebutuhan presentasi serta simulasi investasi.

---

**Dokumen:** P15 - Total Cost of Ownership (TCO) SiKlinik  
**Status:** Final Draft - Estimasi Infrastruktur 12 Bulan  
**Versi:** 1.0
