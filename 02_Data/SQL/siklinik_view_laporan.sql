-- ============================================================
-- SiKlinik - VIEW LAPORAN (PostgreSQL 14+)
-- Mendukung UC09 (Pelaporan dan Evaluasi), UC06 (stok) dan UC16 (langganan).
-- Jalankan SETELAH siklinik_skema_fisik.sql. Aman dijalankan ulang
-- (CREATE OR REPLACE VIEW), selama daftar kolom view tidak berubah.
--
-- Aturan pakai (sesuai Bagian 4.4 laporan):
--   * Setiap view klinik memuat kolom id_klinik. Aplikasi WAJIB menambah
--     WHERE id_klinik = <id_klinik dari token pengguna>, tidak dari parameter.
--   * Dua view terakhir (v_platform_*) khusus akun platform SiKlinik
--     (customer success, pemilik, admin keuangan siklinik); jangan dibuka
--     ke pengguna klinik.
--   * Tanggal dan bulan dihitung menurut zona waktu Asia/Jakarta.
--   * Tagihan berstatus 'batal' dan kunjungan 'batal' tidak dihitung
--     sebagai pendapatan.
-- ============================================================
BEGIN;

-- ------------------------------------------------------------
-- 1. Kunjungan per hari
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_laporan_kunjungan_harian AS
SELECT k.id_klinik,
       (k.tgl_kunjungan AT TIME ZONE 'Asia/Jakarta')::date            AS tanggal,
       COUNT(*)                                                        AS total_kunjungan,
       COUNT(DISTINCT k.id_pasien)                                     AS jumlah_pasien,
       COUNT(*) FILTER (WHERE k.status_kunjungan = 'selesai')          AS selesai,
       COUNT(*) FILTER (WHERE k.status_kunjungan IN ('menunggu','diperiksa')) AS berjalan,
       COUNT(*) FILTER (WHERE k.status_kunjungan = 'batal')            AS batal,
       COUNT(*) FILTER (WHERE k.jenis_pendaftaran = 'onsite')          AS onsite,
       COUNT(*) FILTER (WHERE k.jenis_pendaftaran = 'online')          AS online,
       COUNT(*) FILTER (WHERE k.jenis_penjamin = 'umum')               AS penjamin_umum,
       COUNT(*) FILTER (WHERE k.jenis_penjamin = 'BPJS')               AS penjamin_bpjs,
       COUNT(*) FILTER (WHERE k.jenis_penjamin = 'asuransi')           AS penjamin_asuransi
FROM kunjungan k
GROUP BY k.id_klinik, (k.tgl_kunjungan AT TIME ZONE 'Asia/Jakarta')::date;

-- ------------------------------------------------------------
-- 2. Kinerja dokter/bidan per bulan
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_laporan_kinerja_dokter AS
SELECT k.id_klinik,
       to_char(k.tgl_kunjungan AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM') AS bulan,
       t.id_tenaga_medis,
       t.nama                                                          AS nama_tenaga,
       t.jenis_tenaga,
       t.spesialisasi,
       COUNT(*)                                                        AS total_kunjungan,
       COUNT(*) FILTER (WHERE k.status_kunjungan = 'selesai')          AS selesai,
       COUNT(*) FILTER (WHERE k.status_kunjungan = 'batal')            AS batal,
       COUNT(DISTINCT k.id_pasien)                                     AS jumlah_pasien
FROM kunjungan k
JOIN tenaga_medis t ON t.id_klinik = k.id_klinik AND t.id_tenaga_medis = k.id_tenaga_medis
GROUP BY k.id_klinik, to_char(k.tgl_kunjungan AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM'),
         t.id_tenaga_medis, t.nama, t.jenis_tenaga, t.spesialisasi;

-- ------------------------------------------------------------
-- 3. Pasien baru per bulan
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_laporan_pasien_baru_bulanan AS
SELECT id_klinik,
       to_char(tgl_registrasi, 'YYYY-MM')                  AS bulan,
       COUNT(*)                                            AS pasien_baru,
       COUNT(*) FILTER (WHERE jenis_kelamin = 'laki-laki') AS laki_laki,
       COUNT(*) FILTER (WHERE jenis_kelamin = 'perempuan') AS perempuan,
       COUNT(*) FILTER (WHERE no_bpjs IS NOT NULL)         AS punya_bpjs
FROM pasien
GROUP BY id_klinik, to_char(tgl_registrasi, 'YYYY-MM');

-- ------------------------------------------------------------
-- 4. Diagnosis terbanyak per bulan (dari kunjungan selesai)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_laporan_diagnosis_bulanan AS
SELECT r.id_klinik,
       to_char(k.tgl_kunjungan AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM') AS bulan,
       btrim(r.diagnosis)                                              AS diagnosis,
       COUNT(*)                                                        AS jumlah_kasus
FROM rekam_medis r
JOIN kunjungan k ON k.id_klinik = r.id_klinik AND k.id_kunjungan = r.id_kunjungan
WHERE k.status_kunjungan = 'selesai' AND btrim(COALESCE(r.diagnosis, '')) <> ''
GROUP BY r.id_klinik, to_char(k.tgl_kunjungan AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM'),
         btrim(r.diagnosis);

-- ------------------------------------------------------------
-- 5. Pendapatan: penerimaan kas per hari dan metode bayar
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_laporan_pendapatan_harian AS
SELECT p.id_klinik,
       (p.tgl_bayar AT TIME ZONE 'Asia/Jakarta')::date AS tanggal,
       p.metode_bayar,
       COUNT(*)                                        AS jumlah_transaksi,
       SUM(p.jumlah_bayar)                             AS total_diterima
FROM pembayaran p
GROUP BY p.id_klinik, (p.tgl_bayar AT TIME ZONE 'Asia/Jakarta')::date, p.metode_bayar;

-- Penerimaan kas per bulan, satu kolom per metode bayar
CREATE OR REPLACE VIEW v_laporan_pendapatan_bulanan AS
SELECT p.id_klinik,
       to_char(p.tgl_bayar AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM')       AS bulan,
       COUNT(*)                                                           AS jumlah_transaksi,
       COALESCE(SUM(p.jumlah_bayar) FILTER (WHERE p.metode_bayar = 'tunai'),    0) AS tunai,
       COALESCE(SUM(p.jumlah_bayar) FILTER (WHERE p.metode_bayar = 'transfer'), 0) AS transfer,
       COALESCE(SUM(p.jumlah_bayar) FILTER (WHERE p.metode_bayar = 'QRIS'),     0) AS qris,
       COALESCE(SUM(p.jumlah_bayar) FILTER (WHERE p.metode_bayar = 'kartu'),    0) AS kartu,
       SUM(p.jumlah_bayar)                                                AS total_diterima
FROM pembayaran p
GROUP BY p.id_klinik, to_char(p.tgl_bayar AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM');

-- ------------------------------------------------------------
-- 6. Pendapatan menurut sumber: tiap layanan dan obat (tagihan tidak batal)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_laporan_pendapatan_per_item AS
SELECT t.id_klinik,
       to_char(t.tgl_tagihan AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM') AS bulan,
       CASE WHEN d.id_layanan IS NOT NULL THEN 'layanan' ELSE 'obat' END AS sumber,
       d.deskripsi,
       SUM(d.qty)                                                    AS total_qty,
       SUM(d.subtotal)                                               AS total_nilai
FROM detail_tagihan d
JOIN tagihan t ON t.id_klinik = d.id_klinik AND t.id_tagihan = d.id_tagihan
WHERE t.status_tagihan <> 'batal'
GROUP BY t.id_klinik, to_char(t.tgl_tagihan AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM'),
         CASE WHEN d.id_layanan IS NOT NULL THEN 'layanan' ELSE 'obat' END, d.deskripsi;

-- ------------------------------------------------------------
-- 7. Tagihan belum lunas (piutang) beserta sisa dan umurnya
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_laporan_tagihan_belum_lunas AS
SELECT t.id_klinik,
       t.id_tagihan,
       t.id_kunjungan,
       p.no_rm,
       p.nama                                                        AS nama_pasien,
       k.jenis_penjamin,
       t.tgl_tagihan,
       t.total,
       COALESCE(b.terbayar, 0)                                       AS terbayar,
       t.total - COALESCE(b.terbayar, 0)                             AS sisa,
       ((now() AT TIME ZONE 'Asia/Jakarta')::date
          - (t.tgl_tagihan AT TIME ZONE 'Asia/Jakarta')::date)       AS umur_hari
FROM tagihan t
JOIN kunjungan k ON k.id_klinik = t.id_klinik AND k.id_kunjungan = t.id_kunjungan
JOIN pasien p    ON p.id_klinik = k.id_klinik AND p.id_pasien = k.id_pasien
LEFT JOIN (SELECT id_klinik, id_tagihan, SUM(jumlah_bayar) AS terbayar
           FROM pembayaran GROUP BY id_klinik, id_tagihan) b
       ON b.id_klinik = t.id_klinik AND b.id_tagihan = t.id_tagihan
WHERE t.status_tagihan = 'belum lunas';

-- ------------------------------------------------------------
-- 8. Posisi stok per obat (hanya obat aktif)
--    status_stok: habis | menipis (total aktif <= 20) | aman
--    Stok kedaluwarsa tidak dihitung sebagai stok tersedia.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_laporan_stok_obat AS
WITH hari_ini AS (SELECT (now() AT TIME ZONE 'Asia/Jakarta')::date AS d)
SELECT o.id_klinik,
       o.id_obat,
       o.kode_obat,
       o.nama_obat,
       o.satuan,
       o.kategori,
       COALESCE(SUM(s.jumlah) FILTER (WHERE s.tgl_kedaluwarsa >= h.d), 0)                      AS stok_tersedia,
       COALESCE(SUM(s.jumlah) FILTER (WHERE s.tgl_kedaluwarsa >= h.d
                                        AND s.tgl_kedaluwarsa <= h.d + 90), 0)                 AS stok_hampir_kedaluwarsa,
       COALESCE(SUM(s.jumlah) FILTER (WHERE s.tgl_kedaluwarsa < h.d), 0)                       AS stok_kedaluwarsa,
       MIN(s.tgl_kedaluwarsa) FILTER (WHERE s.jumlah > 0 AND s.tgl_kedaluwarsa >= h.d)         AS kedaluwarsa_terdekat,
       CASE
         WHEN COALESCE(SUM(s.jumlah) FILTER (WHERE s.tgl_kedaluwarsa >= h.d), 0) = 0  THEN 'habis'
         WHEN COALESCE(SUM(s.jumlah) FILTER (WHERE s.tgl_kedaluwarsa >= h.d), 0) <= 20 THEN 'menipis'
         ELSE 'aman'
       END                                                                                     AS status_stok
FROM obat o
CROSS JOIN hari_ini h
LEFT JOIN stok_obat s ON s.id_klinik = o.id_klinik AND s.id_obat = o.id_obat
WHERE o.status_aktif
GROUP BY o.id_klinik, o.id_obat, o.kode_obat, o.nama_obat, o.satuan, o.kategori;

-- Batch yang sudah/akan kedaluwarsa (<= 90 hari) dan masih ada isinya
CREATE OR REPLACE VIEW v_laporan_stok_kedaluwarsa AS
SELECT s.id_klinik,
       s.id_stok,
       o.kode_obat,
       o.nama_obat,
       s.no_batch,
       s.jumlah,
       s.tgl_kedaluwarsa,
       s.tgl_kedaluwarsa - (now() AT TIME ZONE 'Asia/Jakarta')::date AS sisa_hari,
       CASE WHEN s.tgl_kedaluwarsa < (now() AT TIME ZONE 'Asia/Jakarta')::date
            THEN 'kedaluwarsa' ELSE 'hampir kedaluwarsa' END          AS status_batch
FROM stok_obat s
JOIN obat o ON o.id_klinik = s.id_klinik AND o.id_obat = s.id_obat
WHERE s.jumlah > 0
  AND s.tgl_kedaluwarsa <= (now() AT TIME ZONE 'Asia/Jakarta')::date + 90;

-- ------------------------------------------------------------
-- 9. Obat paling banyak diserahkan per bulan
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_laporan_obat_terlaris AS
SELECT p.id_klinik,
       to_char(p.tgl_penyerahan AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM') AS bulan,
       o.id_obat,
       o.kode_obat,
       o.nama_obat,
       o.satuan,
       SUM(p.jumlah)                                                    AS total_diserahkan
FROM penyerahan_obat p
JOIN detail_resep d ON d.id_klinik = p.id_klinik AND d.id_detail_resep = p.id_detail_resep
JOIN obat o         ON o.id_klinik = d.id_klinik AND o.id_obat = d.id_obat
GROUP BY p.id_klinik, to_char(p.tgl_penyerahan AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM'),
         o.id_obat, o.kode_obat, o.nama_obat, o.satuan;

-- ------------------------------------------------------------
-- 10. Resep yang masih menunggu diserahkan (antrian farmasi)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_antrian_farmasi AS
SELECT s.id_klinik,
       s.id_resep,
       s.tgl_resep,
       p.no_rm,
       p.nama                       AS nama_pasien,
       tm.nama                      AS nama_dokter,
       COUNT(d.id_detail_resep)     AS jumlah_item
FROM resep s
JOIN rekam_medis r ON r.id_klinik = s.id_klinik AND r.id_rekam_medis = s.id_rekam_medis
JOIN kunjungan k   ON k.id_klinik = r.id_klinik AND k.id_kunjungan = r.id_kunjungan
JOIN pasien p      ON p.id_klinik = k.id_klinik AND p.id_pasien = k.id_pasien
JOIN tenaga_medis tm ON tm.id_klinik = s.id_klinik AND tm.id_tenaga_medis = s.id_tenaga_medis
LEFT JOIN detail_resep d ON d.id_klinik = s.id_klinik AND d.id_resep = s.id_resep
WHERE s.status_resep = 'menunggu'
GROUP BY s.id_klinik, s.id_resep, s.tgl_resep, p.no_rm, p.nama, tm.nama;

-- ------------------------------------------------------------
-- 11. KHUSUS PLATFORM SIKLINIK - ringkasan langganan tiap klinik
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW v_platform_langganan_klinik AS
SELECT k.id_klinik,
       k.nama_klinik,
       k.status_langganan,
       k.tgl_bergabung,
       pk.nama_paket,
       pk.harga_bulanan,
       COUNT(tl.id_tagihan_langganan)                                        AS jumlah_tagihan,
       COUNT(*) FILTER (WHERE tl.status_bayar = 'dibayar')                   AS dibayar,
       COUNT(*) FILTER (WHERE tl.status_bayar = 'belum dibayar')             AS belum_dibayar,
       COUNT(*) FILTER (WHERE tl.status_bayar = 'terlambat')                 AS terlambat,
       COALESCE(SUM(tl.jumlah) FILTER (WHERE tl.status_bayar <> 'dibayar'), 0) AS total_tunggakan,
       COALESCE(SUM(tl.jumlah) FILTER (WHERE tl.status_bayar = 'dibayar'), 0)  AS total_dibayar
FROM klinik k
JOIN paket_langganan pk ON pk.id_paket = k.id_paket
LEFT JOIN tagihan_langganan tl ON tl.id_klinik = k.id_klinik
GROUP BY k.id_klinik, k.nama_klinik, k.status_langganan, k.tgl_bergabung,
         pk.nama_paket, pk.harga_bulanan;

-- KHUSUS PLATFORM SIKLINIK - tagihan langganan yang belum dibayar
CREATE OR REPLACE VIEW v_platform_tagihan_menunggak AS
SELECT tl.id_tagihan_langganan,
       tl.id_klinik,
       k.nama_klinik,
       k.status_langganan,
       tl.periode,
       tl.jumlah,
       tl.tgl_jatuh_tempo,
       tl.status_bayar,
       GREATEST((now() AT TIME ZONE 'Asia/Jakarta')::date - tl.tgl_jatuh_tempo, 0) AS hari_terlambat
FROM tagihan_langganan tl
JOIN klinik k ON k.id_klinik = tl.id_klinik
WHERE tl.status_bayar <> 'dibayar';

COMMIT;
