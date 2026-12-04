P15 · Estimasi Biaya Infrastruktur 12 Bulan (TCO) SiKlinik

Tanggal: 4 Desember 2026
Mata uang: USD & IDR
Kurs asumsi: Rp18.410/USD
Periode estimasi: 12 bulan
Sumber harga: Railway, Cloudflare, Fonnte, dan Rumahweb. Diakses 4 Desember 2026.

1. Asumsi Pemakaian & Konteks Bisnis

SiKlinik merupakan produk inisiatif startup berbasis Software as a Service (SaaS) yang dikembangkan untuk membantu digitalisasi operasional Klinik Pratama, meliputi pengelolaan pasien, antrean, rekam medis, dan administrasi klinik.

Dalam skenario bisnis ini, Klinik Pratama Sehat Sentosa diposisikan sebagai Persona atau representasi calon pengguna pertama (Pilot Project) untuk kebutuhan simulasi bisnis dan demonstrasi produk, bukan sebagai mitra atau klien yang telah memiliki kontrak kerja sama.

Estimasi infrastruktur disusun berdasarkan target penggunaan awal dan kemungkinan pertumbuhan jumlah klinik.

1.1 Asumsi Penggunaan
Variabel	Nilai
Target Klinik (Pilot & Early Adopters)	1–10 Klinik
Kunjungan pasien per bulan (per klinik)	±500 Pasien
Total kunjungan pasien (10 klinik)	±5.000 Pasien/bulan
Transaksi database (rekam medis, antrean, administrasi)	±5.000 baris/bulan/klinik
Pengguna dashboard (Dokter, Kasir, Admin)	3–5 pengguna/klinik
Estimasi penyimpanan database	< 2 GB
Egress / Bandwidth	< 50 GB/bulan
1.2 Asumsi Infrastruktur

Arsitektur infrastruktur SiKlinik menggunakan pendekatan aplikasi dan database terpisah (decoupled architecture) yang di-hosting pada platform Railway.

Komponen	Teknologi
Aplikasi	Laravel (PHP 8.x)
Deployment / Hosting	Railway
Database utama	MySQL (Railway Managed Database)
Domain	.com / .id
Backup Object Storage	Cloudflare R2
Notifikasi WhatsApp	Fonnte
CDN, DNS, dan SSL	Cloudflare
Monitoring	UptimeRobot
2. Skenario A · Akademik / Gratis (Fase UAT P15)

Skenario ini digunakan untuk pengembangan, demonstrasi akademik, dan User Acceptance Test (UAT) internal. Seluruh layanan menggunakan paket gratis dengan batas penggunaan masing-masing penyedia.

Komponen	Paket	Biaya/bulan	Catatan
Aplikasi	Railway Free Trial	$0	Kredit $5 untuk 30 hari pertama.
Database	Railway MySQL (Free)	$0	Kuota terbatas 0.5 GB RAM, 1 vCPU, 0.5 GB volume.
Domain	*.up.railway.app	$0	Menggunakan subdomain gratis.
SSL/HTTPS	Railway / Cloudflare	$0	Sertifikat SSL tersedia otomatis.
Backup Storage	Cloudflare R2 Free	$0	Dalam batas kuota gratis.
WA API	Fonnte Free	$0	Mengikuti kuota paket gratis yang berlaku.
TOTAL		$0	
Risiko Skenario A
Kredit gratis $5 hanya berlaku 30 hari pertama.
Paket gratis Railway memiliki batas RAM, CPU, dan volume yang ketat.
Database dan aplikasi berbagi kuota resource yang sama.
Backup dan pemulihan data memiliki keterbatasan sesuai layanan yang digunakan.
Kuota WhatsApp API terbatas.
Tidak disarankan untuk menyimpan data pasien produksi tanpa pengamanan, kontrol akses, dan mekanisme backup yang memadai.
3. Skenario B · Produksi Awal (Rekomendasi)

Skenario ini merupakan estimasi infrastruktur ketika SiKlinik mulai dipersiapkan untuk penggunaan komersial.

Untuk tahap ini, digunakan Railway Pro yang memberikan kredit penggunaan $20/bulan dengan akses penuh ke fitur produksi, serta database MySQL terkelola yang berjalan di atas volume penyimpanan persisten.

3.1 Opsi 1 · Hemat (Railway Pro + MySQL Managed)
Komponen	Paket	Biaya/bulan (USD)	Biaya/bulan (IDR)	Biaya/tahun (IDR)
Aplikasi + Database	Railway Pro (App + MySQL)	$20	Rp368.200	Rp4.418.400
Domain	.com (Rumahweb)	-	Rp18.750	Rp225.000
Backup Storage	Cloudflare R2 (5 GB)	$0	Rp0	Rp0
WA API	Fonnte Lite	-	Rp25.000	Rp300.000
CDN/WAF & SSL	Cloudflare Free	$0	Rp0	Rp0
TOTAL		±$20	Rp411.950	Rp4.943.400
Kontingensi 20%			Rp82.390	Rp988.680
TOTAL + KONTINGENSI			±Rp494.340	±Rp5.932.080

Asumsi perhitungan Railway:

Paket Pro: $20/bulan, sudah termasuk $20 kredit penggunaan bulanan.
Aplikasi Laravel (PHP-FPM + Nginx) dan MySQL berjalan sebagai service terpisah dalam satu proyek Railway.
Estimasi penggunaan: 1 service aplikasi (0.5–1 GB RAM) + 1 service MySQL (0.5–1 GB RAM) + volume storage < 1 GB.
Total estimasi penggunaan per bulan berada dalam batas kredit $20. Jika penggunaan melebihi kredit, kelebihan akan ditagih berdasarkan tarif usage-based (RAM ~$10/GB/bulan, CPU ~$20/vCPU/bulan, volume ~$0.15/GB/bulan).
Biaya aktual dapat berubah mengikuti pemakaian CPU, RAM, dan storage.

Cloudflare R2 diasumsikan masih berada dalam kuota gratis, yaitu hingga 10 GB penyimpanan standar dan batas operasi gratis yang berlaku. Backup harus dikonfigurasi secara terpisah agar benar-benar berjalan.

3.2 Opsi 2 · Premium (Railway Pro + Database Eksternal)

Jika di kemudian hari diperlukan skalabilitas database yang lebih tinggi atau pemisahan beban, database MySQL dapat dipindahkan ke penyedia eksternal seperti Aiven atau PlanetScale.

Komponen	Paket	Biaya/bulan (USD)	Biaya/bulan (IDR)	Biaya/tahun (IDR)
Aplikasi	Railway Pro	$20	Rp368.200	Rp4.418.400
Database	Aiven MySQL (Basic) / Eksternal	±$25	±Rp460.250	±Rp5.523.000
Domain	.com (Rumahweb)	-	Rp18.750	Rp225.000
Backup Database	Termasuk penyedia eksternal	Termasuk	Rp0	Rp0
WA API	Fonnte Lite	-	Rp25.000	Rp300.000
CDN/WAF & SSL	Cloudflare Free	$0	Rp0	Rp0
TOTAL		±$45	Rp872.200	Rp10.466.400
Kontingensi 20%			Rp174.440	Rp2.093.280
TOTAL + KONTINGENSI			Rp1.046.640	Rp12.559.680

Opsi ini memberikan jaminan high availability dan backup otomatis dari penyedia database eksternal, dengan konsekuensi biaya yang lebih tinggi.

3.3 Analisis Bisnis (Untuk Investor)

Berdasarkan kedua alternatif infrastruktur tersebut, Opsi 1 (Railway Pro) menjadi pilihan yang lebih ekonomis untuk tahap produksi awal SiKlinik.

Dengan memasukkan kontingensi sebesar 20%, estimasi kebutuhan anggaran infrastruktur mencapai sekitar Rp494.340 per bulan atau Rp5.932.080 per tahun.

Jika SiKlinik menetapkan harga lisensi sebesar Rp1.500.000 per bulan untuk setiap klinik, simulasi pendapatan dan biaya infrastruktur adalah sebagai berikut:

Indikator	Nilai
Harga lisensi per klinik/bulan	Rp1.500.000
Estimasi biaya infrastruktur/bulan (dengan kontingensi)	Rp494.340
Pendapatan dari 1 klinik	Rp1.500.000
Sisa setelah biaya infrastruktur	Rp1.005.660
Pendapatan dari 10 klinik	Rp15.000.000
Sisa setelah biaya infrastruktur	Rp14.505.660

Analisis BEP:

Secara sederhana, satu klinik berlangganan sudah dapat menutupi estimasi biaya infrastruktur bulanan pada Opsi 1, dengan sisa margin yang sangat sehat.

Namun, perhitungan tersebut merupakan BEP berdasarkan biaya infrastruktur saja (infrastructure-only break-even), bukan BEP keseluruhan perusahaan.

Biaya pengembangan, gaji tim, pemasaran, administrasi, pajak, dan biaya operasional lainnya tetap harus diperhitungkan untuk menentukan profitabilitas bisnis secara keseluruhan.

4. Skenario C · Tumbuh (Scale-Up: >10 Klinik)

Ketika SiKlinik telah digunakan oleh lebih dari 10 klinik, kebutuhan infrastruktur diperkirakan meningkat seiring bertambahnya jumlah pengguna, transaksi database, penyimpanan, dan aktivitas aplikasi.

Pada tahap ini, peningkatan kapasitas dilakukan secara bertahap berdasarkan pemakaian aktual. Railway akan menagih penggunaan di atas kredit $20 sesuai tarif usage-based.

4.1 Estimasi Biaya Scale-Up
Komponen	Paket	Biaya/bulan (USD)	Biaya/bulan (IDR)
Aplikasi	Railway Pro + estimasi tambahan usage	±$30	±Rp552.300
Database
