-- =====================================================================
-- SiKlinik · 13_migrasi_rekonsiliasi.sql
-- Bukti migrasi: jumlah sumber = masuk + ditolak, nominal rupiah cocok, tidak ada
-- pelanggaran aturan bisnis, semua baris ditolak punya alasan.
-- Pakai: psql -d siklinik -v batch=MIG-2026-01 -f 13_migrasi_rekonsiliasi.sql
-- Hasil benar: semua baris bagian A berlabel LULUS; bagian B semua 0 baris.
-- Hanya membaca data (SELECT); aman dijalankan kapan saja.
-- =====================================================================
\echo '== A. REKONSILIASI (harus LULUS semua) =='
SELECT 'A1 sumber = masuk + ditolak' AS uji,
       b.baris_sumber || ' = ' || b.baris_masuk || ' + ' || b.baris_ditolak AS rincian,
       CASE WHEN b.baris_sumber = b.baris_masuk + b.baris_ditolak THEN 'LULUS' ELSE 'GAGAL' END AS hasil
FROM migrasi.batch b WHERE b.batch_id = :'batch'
UNION ALL
SELECT 'A2 jumlah staging = jumlah sumber', (SELECT count(*) FROM migrasi.stg_register_lama)::text,
       CASE WHEN (SELECT count(*) FROM migrasi.stg_register_lama) = b.baris_sumber THEN 'LULUS' ELSE 'GAGAL' END
FROM migrasi.batch b WHERE b.batch_id = :'batch'
UNION ALL
SELECT 'A3 jejak = baris masuk', (SELECT count(*) FROM migrasi.jejak WHERE batch_id = :'batch')::text,
       CASE WHEN (SELECT count(*) FROM migrasi.jejak WHERE batch_id = :'batch') = b.baris_masuk THEN 'LULUS' ELSE 'GAGAL' END
FROM migrasi.batch b WHERE b.batch_id = :'batch'
UNION ALL
SELECT 'A4 setiap baris ditolak punya alasan', (SELECT count(*) FROM migrasi.tolak WHERE batch_id = :'batch')::text,
       CASE WHEN (SELECT count(*) FROM migrasi.tolak WHERE batch_id = :'batch') = b.baris_ditolak
             AND NOT EXISTS (SELECT 1 FROM migrasi.tolak WHERE batch_id = :'batch' AND coalesce(alasan,'') = '') THEN 'LULUS' ELSE 'GAGAL' END
FROM migrasi.batch b WHERE b.batch_id = :'batch'
UNION ALL
SELECT 'A5 kunjungan baru = baris masuk',
       (SELECT count(*) FROM kunjungan k JOIN migrasi.jejak j USING (id_kunjungan) WHERE j.batch_id = :'batch')::text,
       CASE WHEN (SELECT count(*) FROM kunjungan k JOIN migrasi.jejak j USING (id_kunjungan) WHERE j.batch_id = :'batch') = b.baris_masuk THEN 'LULUS' ELSE 'GAGAL' END
FROM migrasi.batch b WHERE b.batch_id = :'batch'
UNION ALL
SELECT 'A6 rekam medis = kunjungan tidak batal',
       (SELECT count(*) FROM rekam_medis r JOIN migrasi.jejak j USING (id_kunjungan) WHERE j.batch_id = :'batch')::text,
       CASE WHEN (SELECT count(*) FROM rekam_medis r JOIN migrasi.jejak j USING (id_kunjungan) WHERE j.batch_id = :'batch')
               = (SELECT count(*) FROM kunjungan k JOIN migrasi.jejak j USING (id_kunjungan) WHERE j.batch_id = :'batch' AND k.status_kunjungan <> 'batal') THEN 'LULUS' ELSE 'GAGAL' END
FROM migrasi.batch b WHERE b.batch_id = :'batch'
UNION ALL
-- nominal: total bayar "Lunas" di staging (baris yang masuk) = total pembayaran di database
SELECT 'A7 total rupiah lunas: staging = database',
       coalesce(s.total,0) || ' vs ' || coalesce(d.total,0),
       CASE WHEN coalesce(s.total,0) = coalesce(d.total,0) THEN 'LULUS' ELSE 'GAGAL' END
-- no_lama dobel: hanya kemunculan pertama yang masuk (sama dengan aturan di 12_), sisanya ditolak
FROM (SELECT sum(nullif(regexp_replace(coalesce(g.jumlah_bayar,''),'\D','','g'),'')::BIGINT) AS total
      FROM (SELECT x.*, row_number() OVER (PARTITION BY btrim(x.no_lama) ORDER BY x.ctid) AS rn
            FROM migrasi.stg_register_lama x) g
      WHERE g.rn = 1 AND lower(btrim(g.status_bayar)) = 'lunas'
        AND btrim(g.no_lama) IN (SELECT no_lama FROM migrasi.jejak WHERE batch_id = :'batch')) s,
     (SELECT sum(pb.jumlah_bayar) AS total
      FROM pembayaran pb JOIN tagihan t USING (id_tagihan) JOIN migrasi.jejak j ON j.id_kunjungan = t.id_kunjungan
      WHERE j.batch_id = :'batch') d
UNION ALL
SELECT 'A8 tagihan.total = jumlah subtotal detail (batch)',
       coalesce(sum(t.total),0) || ' vs ' || coalesce(sum(x.sub),0),
       CASE WHEN coalesce(sum(t.total),0) = coalesce(sum(x.sub),0) THEN 'LULUS' ELSE 'GAGAL' END
FROM tagihan t JOIN migrasi.jejak j ON j.id_kunjungan = t.id_kunjungan
LEFT JOIN LATERAL (SELECT sum(d.subtotal) AS sub FROM detail_tagihan d WHERE d.id_klinik = t.id_klinik AND d.id_tagihan = t.id_tagihan) x ON true
WHERE j.batch_id = :'batch';

\echo ''
\echo '== A9. Sebaran status kunjungan & tagihan hasil migrasi =='
SELECT k.status_kunjungan, coalesce(t.status_tagihan,'(tanpa tagihan)') AS status_tagihan, count(*) AS jumlah
FROM kunjungan k JOIN migrasi.jejak j USING (id_kunjungan)
LEFT JOIN tagihan t ON t.id_klinik = k.id_klinik AND t.id_kunjungan = k.id_kunjungan
WHERE j.batch_id = :'batch' GROUP BY 1,2 ORDER BY 3 DESC, 1, 2;

\echo ''
\echo '== A10. Pasien: baru vs dipakai ulang =='
SELECT CASE WHEN pasien_baru THEN 'pasien baru' ELSE 'pasien lama dipakai ulang' END AS jenis, count(DISTINCT id_pasien) AS pasien, count(*) AS kunjungan
FROM migrasi.jejak WHERE batch_id = :'batch' GROUP BY pasien_baru ORDER BY 1;

\echo ''
\echo '== A11. Alasan penolakan (perbaiki di spreadsheet, lalu muat sebagai batch baru) =='
SELECT alasan, count(*) AS jumlah FROM migrasi.tolak WHERE batch_id = :'batch' GROUP BY 1 ORDER BY 2 DESC, 1;

\echo ''
\echo '== A12. Penyesuaian otomatis yang perlu diketahui staf =='
SELECT catatan, count(*) AS jumlah FROM migrasi.jejak WHERE batch_id = :'batch' AND catatan IS NOT NULL GROUP BY 1 ORDER BY 2 DESC, 1 LIMIT 20;

\echo ''
\echo '== B. ATURAN BISNIS (harus 0 baris; logika sama dengan siklinik_cek_data.sql bagian A, C, F, G) =='
\echo 'B1 kunjungan selesai tanpa rekam_medis'
SELECT k.id_kunjungan FROM kunjungan k JOIN migrasi.jejak j USING (id_kunjungan)
WHERE j.batch_id = :'batch' AND k.status_kunjungan = 'selesai'
  AND NOT EXISTS (SELECT 1 FROM rekam_medis r WHERE r.id_kunjungan = k.id_kunjungan);
\echo 'B2 kunjungan batal yang punya rekam_medis atau tagihan aktif'
SELECT k.id_kunjungan FROM kunjungan k JOIN migrasi.jejak j USING (id_kunjungan)
WHERE j.batch_id = :'batch' AND k.status_kunjungan = 'batal'
  AND (EXISTS (SELECT 1 FROM rekam_medis r WHERE r.id_kunjungan = k.id_kunjungan)
       OR EXISTS (SELECT 1 FROM tagihan t WHERE t.id_kunjungan = k.id_kunjungan AND t.status_tagihan <> 'batal'));
\echo 'B3 tagihan lunas tetapi pembayaran kurang dari total, atau pembayaran melebihi total'
SELECT t.id_tagihan FROM tagihan t JOIN migrasi.jejak j ON j.id_kunjungan = t.id_kunjungan,
LATERAL (SELECT coalesce(sum(p.jumlah_bayar),0) AS bayar FROM pembayaran p WHERE p.id_klinik = t.id_klinik AND p.id_tagihan = t.id_tagihan) x
WHERE j.batch_id = :'batch'
  AND ((t.status_tagihan = 'lunas' AND x.bayar < t.total)
       OR (t.status_tagihan = 'belum lunas' AND x.bayar > 0)
       OR x.bayar > t.total);
\echo 'B4 pembayaran lebih awal dari tgl_tagihan'
SELECT p.id_pembayaran FROM pembayaran p JOIN tagihan t USING (id_tagihan) JOIN migrasi.jejak j ON j.id_kunjungan = t.id_kunjungan
WHERE j.batch_id = :'batch' AND p.tgl_bayar < t.tgl_tagihan;
\echo 'B5 NIK ganda dalam satu klinik'
SELECT id_klinik, nik, count(*) FROM pasien WHERE nik IS NOT NULL GROUP BY 1,2 HAVING count(*) > 1;
\echo 'B6 NIK tidak cocok dengan tgl_lahir / jenis_kelamin (digit 7-12)'
SELECT p.id_pasien FROM pasien p JOIN migrasi.jejak j USING (id_pasien)
WHERE j.batch_id = :'batch' AND p.nik IS NOT NULL
  AND (substr(p.nik,11,2) <> to_char(p.tgl_lahir,'YY') OR substr(p.nik,9,2) <> to_char(p.tgl_lahir,'MM')
       OR substr(p.nik,7,2)::int <> extract(day FROM p.tgl_lahir)::int + CASE WHEN p.jenis_kelamin = 'perempuan' THEN 40 ELSE 0 END);
\echo 'B7 kunjungan lebih awal dari tgl_registrasi pasien atau dari tgl_bergabung klinik'
SELECT k.id_kunjungan FROM kunjungan k JOIN migrasi.jejak j USING (id_kunjungan)
JOIN pasien p ON p.id_klinik = k.id_klinik AND p.id_pasien = k.id_pasien
JOIN klinik kl ON kl.id_klinik = k.id_klinik
WHERE j.batch_id = :'batch' AND ((k.tgl_kunjungan AT TIME ZONE 'Asia/Jakarta')::date < p.tgl_registrasi
                                OR (k.tgl_kunjungan AT TIME ZONE 'Asia/Jakarta')::date < kl.tgl_bergabung);
\echo 'B8 kunjungan oleh tenaga bukan dokter/bidan, atau akun pelaku bukan milik klinik'
SELECT k.id_kunjungan FROM kunjungan k JOIN migrasi.jejak j USING (id_kunjungan)
JOIN tenaga_medis t ON t.id_klinik = k.id_klinik AND t.id_tenaga_medis = k.id_tenaga_medis
JOIN akun_pengguna a ON a.id_akun = k.id_akun
WHERE j.batch_id = :'batch' AND (t.jenis_tenaga NOT IN ('dokter','bidan') OR a.id_klinik IS DISTINCT FROM k.id_klinik);
\echo 'B9 no_antrian ganda (klinik + dokter + hari sama)'
SELECT k.id_tenaga_medis, (k.tgl_kunjungan AT TIME ZONE 'Asia/Jakarta')::date AS hari, k.no_antrian, count(*)
FROM kunjungan k WHERE k.id_klinik = (SELECT id_klinik FROM migrasi.batch WHERE batch_id = :'batch')
GROUP BY 1,2,3 HAVING count(*) > 1;
