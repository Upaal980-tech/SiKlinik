-- ============================================================
-- SiKlinik - UJI VIEW LAPORAN DAN STORED PROCEDURE (PostgreSQL 14+)
-- Prasyarat: siklinik_skema_fisik.sql, siklinik_data_dummy_master.sql,
--            siklinik_view_laporan.sql, siklinik_prosedur.sql sudah dijalankan.
--
-- Cara kerja (sama dengan siklinik_uji_constraint.sql):
--   * Satu transaksi, diakhiri ROLLBACK: tidak ada data yang tersisa.
--   * Memakai data dummy klinik 1 (Sentosa). Kunjungan diuji pada Senin
--     2026-11-23 dan Rabu 2026-11-25 (hari praktik dr. Hendra).
--   * Uji negatif memastikan proses DITOLAK dengan SQLSTATE SKxxx yang benar;
--     uji positif memastikan proses berhasil; uji nilai memastikan hasil
--     (stok, total, status, isi view) tepat.
--   * Hasil: LULUS / GAGAL pada tabel hasil_uji (ditampilkan di akhir).
-- Jalankan di database pengembangan sebagai satu skrip utuh.
-- ============================================================
BEGIN;

CREATE TEMP TABLE hasil_uji (
  no SERIAL PRIMARY KEY, kelompok TEXT, deskripsi TEXT, diharapkan TEXT, diperoleh TEXT, status TEXT
);
CREATE TEMP TABLE ctx (k TEXT PRIMARY KEY, v BIGINT);

-- Ambil id yang disimpan
CREATE FUNCTION pg_temp.c(p_k text) RETURNS bigint LANGUAGE sql AS $$ SELECT v FROM ctx WHERE k = p_k $$;

-- Uji negatif: pernyataan HARUS ditolak dengan SQLSTATE tertentu (dan pesan LIKE p_pola bila diisi).
CREATE FUNCTION pg_temp.uji(p_grup text, p_desk text, p_state text, p_pola text, p_sql text)
RETURNS void LANGUAGE plpgsql AS $f$
DECLARE v_state text; v_msg text; v_ok boolean;
BEGIN
  BEGIN
    EXECUTE p_sql;
    RAISE EXCEPTION 'tidak ada error' USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
  END;
  IF v_state = 'ZZ001' THEN
    INSERT INTO hasil_uji (kelompok, deskripsi, diharapkan, diperoleh, status)
    VALUES (p_grup, p_desk, p_state, 'TIDAK ADA ERROR - seharusnya ditolak', 'GAGAL');
  ELSE
    v_ok := v_state = p_state AND (p_pola IS NULL OR v_msg LIKE p_pola);
    INSERT INTO hasil_uji (kelompok, deskripsi, diharapkan, diperoleh, status)
    VALUES (p_grup, p_desk, p_state || COALESCE(' / ' || p_pola, ''), v_state || ' : ' || left(v_msg, 90),
            CASE WHEN v_ok THEN 'LULUS' ELSE 'GAGAL' END);
  END IF;
END $f$;

-- Uji positif: HARUS berhasil. Bila p_simpan diisi, hasil kolom pertama disimpan di ctx.
CREATE FUNCTION pg_temp.uji_ok(p_grup text, p_desk text, p_sql text, p_simpan text DEFAULT NULL)
RETURNS void LANGUAGE plpgsql AS $f$
DECLARE v_err text; v_val bigint;
BEGIN
  BEGIN
    IF p_simpan IS NULL THEN EXECUTE p_sql;
    ELSE EXECUTE p_sql INTO v_val; INSERT INTO ctx VALUES (p_simpan, v_val);
    END IF;
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_err = MESSAGE_TEXT;
    v_err := SQLSTATE || ' : ' || left(v_err, 100);
  END;
  INSERT INTO hasil_uji (kelompok, deskripsi, diharapkan, diperoleh, status)
  VALUES (p_grup, p_desk, 'berhasil', COALESCE(v_err, 'berhasil'), CASE WHEN v_err IS NULL THEN 'LULUS' ELSE 'GAGAL' END);
END $f$;

-- Uji nilai: SELECT boolean HARUS TRUE.
CREATE FUNCTION pg_temp.tegas(p_grup text, p_desk text, p_sql text)
RETURNS void LANGUAGE plpgsql AS $f$
DECLARE v_bool boolean; v_err text;
BEGIN
  BEGIN EXECUTE p_sql INTO v_bool;
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_err = MESSAGE_TEXT; v_err := SQLSTATE || ' : ' || left(v_err, 100);
  END;
  INSERT INTO hasil_uji (kelompok, deskripsi, diharapkan, diperoleh, status)
  VALUES (p_grup, p_desk, 'TRUE', COALESCE(v_err, v_bool::text),
          CASE WHEN v_err IS NULL AND v_bool IS TRUE THEN 'LULUS' ELSE 'GAGAL' END);
END $f$;

DO $uji$
DECLARE
  SENIN  constant text := '''2026-11-23 09:00:00+07''::timestamptz';
  SELASA constant text := '''2026-11-24 09:00:00+07''::timestamptz';
  RABU   constant text := '''2026-11-25 09:00:00+07''::timestamptz';
BEGIN
-- Dummy klinik 1: pasien 1 (BPJS), 2 (tanpa BPJS), 3, 4; dokter tenaga 1 (akun 7), dokter tenaga 2 (akun 8);
-- akun 5 pendaftaran, 6 kasir, 7 dokter, 9 bidan, 10 apoteker; akun 12 = klinik 2; pasien 13, obat 17, layanan 17 = klinik 2.
-- Hari praktik tenaga 1: senin, rabu, jumat. Kuota dibatasi 2 untuk menguji kuota penuh.
UPDATE jadwal_dokter SET kuota = 2 WHERE id_jadwal = 1;

-- ======================= 1. PENDAFTARAN KUNJUNGAN =======================
PERFORM pg_temp.uji_ok('1 Kunjungan', 'daftar pasien 1 (BPJS) pada Senin',
  'SELECT o_id_kunjungan FROM sp_daftar_kunjungan(1,1,1,5,''onsite'',''BPJS'','||SENIN||')', 'k1');
PERFORM pg_temp.tegas('1 Kunjungan', 'no_antrian pertama = 1',
  'SELECT no_antrian = 1 AND status_kunjungan = ''menunggu'' FROM kunjungan WHERE id_kunjungan = pg_temp.c(''k1'')');
PERFORM pg_temp.uji_ok('1 Kunjungan', 'daftar pasien 2 pada Senin (antrian 2)',
  'SELECT o_id_kunjungan FROM sp_daftar_kunjungan(1,2,1,5,''online'',''umum'','||SENIN||')', 'k2');
PERFORM pg_temp.tegas('1 Kunjungan', 'no_antrian kedua = 2',
  'SELECT no_antrian = 2 FROM kunjungan WHERE id_kunjungan = pg_temp.c(''k2'')');
PERFORM pg_temp.uji('1 Kunjungan', 'kuota penuh (kuota 2, sudah 2)', 'SK004', '%Kuota%',
  'SELECT * FROM sp_daftar_kunjungan(1,3,1,5,''onsite'',''umum'','||SENIN||')');
PERFORM pg_temp.uji('1 Kunjungan', 'pasien yang sama pada dokter dan hari yang sama', 'SK002', '%sudah terdaftar%',
  'UPDATE jadwal_dokter SET kuota = 20 WHERE id_jadwal = 1; SELECT * FROM sp_daftar_kunjungan(1,1,1,5,''onsite'',''umum'','||SENIN||')');
PERFORM pg_temp.uji('1 Kunjungan', 'dokter tidak praktik hari Selasa', 'SK004', '%tidak berpraktik%',
  'SELECT * FROM sp_daftar_kunjungan(1,3,1,5,''onsite'',''umum'','||SELASA||')');
PERFORM pg_temp.uji('1 Kunjungan', 'penjamin BPJS tetapi pasien tanpa no_bpjs', 'SK002', '%BPJS%',
  'SELECT * FROM sp_daftar_kunjungan(1,3,1,5,''onsite'',''BPJS'','||RABU||')');
PERFORM pg_temp.uji('1 Kunjungan', 'akun kasir tidak boleh mendaftarkan', 'SK006', '%Peran%',
  'SELECT * FROM sp_daftar_kunjungan(1,3,1,6,''onsite'',''umum'','||RABU||')');
PERFORM pg_temp.uji('1 Kunjungan', 'akun milik klinik lain', 'SK006', NULL,
  'SELECT * FROM sp_daftar_kunjungan(1,3,1,12,''onsite'',''umum'','||RABU||')');
PERFORM pg_temp.uji('1 Kunjungan', 'pasien milik klinik lain', 'SK001', NULL,
  'SELECT * FROM sp_daftar_kunjungan(1,13,1,5,''onsite'',''umum'','||RABU||')');
PERFORM pg_temp.uji('1 Kunjungan', 'tenaga medis bukan dokter/bidan (perawat id 5)', 'SK002', NULL,
  'SELECT * FROM sp_daftar_kunjungan(1,3,5,5,''onsite'',''umum'','||RABU||')');
PERFORM pg_temp.uji('1 Kunjungan', 'jenis_pendaftaran tidak valid ditolak CHECK', '23514', NULL,
  'SELECT * FROM sp_daftar_kunjungan(1,3,1,5,''telepon'',''umum'','||RABU||')');
PERFORM pg_temp.uji_ok('1 Kunjungan', 'daftar pasien 3 pada Rabu (antrian 1 hari lain)',
  'SELECT o_id_kunjungan FROM sp_daftar_kunjungan(1,3,1,5,''onsite'',''umum'','||RABU||')', 'k3');
PERFORM pg_temp.tegas('1 Kunjungan', 'antrian dihitung per hari: Rabu mulai dari 1',
  'SELECT no_antrian = 1 FROM kunjungan WHERE id_kunjungan = pg_temp.c(''k3'')');

-- ======================= 2. PEMERIKSAAN & REKAM MEDIS =======================
PERFORM pg_temp.uji('2 Rekam medis', 'mulai pemeriksaan oleh kasir ditolak', 'SK006', NULL,
  'SELECT sp_mulai_pemeriksaan(1, pg_temp.c(''k1''), 6)');
PERFORM pg_temp.uji_ok('2 Rekam medis', 'mulai pemeriksaan kunjungan 1 oleh dokter',
  'SELECT sp_mulai_pemeriksaan(1, pg_temp.c(''k1''), 7)');
PERFORM pg_temp.uji('2 Rekam medis', 'mulai pemeriksaan dua kali', 'SK002', NULL,
  'SELECT sp_mulai_pemeriksaan(1, pg_temp.c(''k1''), 7)');
PERFORM pg_temp.uji('2 Rekam medis', 'diagnosis kosong ditolak', 'SK002', '%wajib%',
  'SELECT sp_selesaikan_pemeriksaan(1, pg_temp.c(''k1''), 1, 7, ''demam'', ''TD 120/80'', '' '', NULL, NULL)');
PERFORM pg_temp.uji('2 Rekam medis', 'akun dokter 7 mengisi atas nama tenaga dokter lain (id 2)', 'SK006', NULL,
  'SELECT sp_selesaikan_pemeriksaan(1, pg_temp.c(''k1''), 2, 7, ''demam'', NULL, ''ISPA'', NULL, NULL)');
PERFORM pg_temp.uji('2 Rekam medis', 'tenaga apoteker tidak boleh membuat rekam medis', 'SK002', NULL,
  'SELECT sp_selesaikan_pemeriksaan(1, pg_temp.c(''k1''), 6, 7, ''demam'', NULL, ''ISPA'', NULL, NULL)');
PERFORM pg_temp.uji_ok('2 Rekam medis', 'selesaikan pemeriksaan kunjungan 1',
  'SELECT sp_selesaikan_pemeriksaan(1, pg_temp.c(''k1''), 1, 7, ''demam 3 hari'', ''TD 120/80, suhu 38,2'', ''ISPA'', ''edukasi'', NULL)', 'rm1');
PERFORM pg_temp.tegas('2 Rekam medis', 'kunjungan otomatis berstatus selesai',
  'SELECT status_kunjungan = ''selesai'' FROM kunjungan WHERE id_kunjungan = pg_temp.c(''k1'')');
PERFORM pg_temp.uji('2 Rekam medis', 'kunjungan yang sudah selesai tidak dapat diselesaikan lagi', 'SK002', NULL,
  'SELECT sp_selesaikan_pemeriksaan(1, pg_temp.c(''k1''), 1, 7, ''x'', NULL, ''y'', NULL, NULL)');
PERFORM pg_temp.uji_ok('2 Rekam medis', 'ubah rekam medis',
  'SELECT sp_ubah_rekam_medis(1, pg_temp.c(''rm1''), 7, ''demam 3 hari'', ''TD 120/80'', ''ISPA akut'', ''edukasi'', ''kontrol 3 hari'')');
PERFORM pg_temp.tegas('2 Rekam medis', 'tgl_diubah terisi dan tidak lebih awal dari tgl_dibuat',
  'SELECT tgl_diubah >= tgl_dibuat AND diagnosis = ''ISPA akut'' FROM rekam_medis WHERE id_rekam_medis = pg_temp.c(''rm1'')');
PERFORM pg_temp.uji('2 Rekam medis', 'kunjungan dengan rekam medis tidak dapat dibatalkan', 'SK002', '%rekam medis%',
  'SELECT sp_batalkan_kunjungan(1, pg_temp.c(''k1''), 5)');
PERFORM pg_temp.uji('2 Rekam medis', 'pembatalan oleh dokter ditolak', 'SK006', NULL,
  'SELECT sp_batalkan_kunjungan(1, pg_temp.c(''k2''), 7)');
PERFORM pg_temp.uji_ok('2 Rekam medis', 'batalkan kunjungan 2 (belum diperiksa)',
  'SELECT sp_batalkan_kunjungan(1, pg_temp.c(''k2''), 5)');
PERFORM pg_temp.uji('2 Rekam medis', 'batalkan dua kali', 'SK002', NULL,
  'SELECT sp_batalkan_kunjungan(1, pg_temp.c(''k2''), 5)');
PERFORM pg_temp.uji('2 Rekam medis', 'tagihan untuk kunjungan batal ditolak', 'SK002', '%dibatalkan%',
  'SELECT sp_buat_tagihan(1, pg_temp.c(''k2''), 6, ''[{"id_layanan":1,"qty":1}]'')');

-- ======================= 3. STOK & RESEP =======================
PERFORM pg_temp.uji('3 Stok', 'batch kedaluwarsa ditolak', 'SK002', '%kedaluwarsa%',
  'SELECT sp_tambah_stok(1, 1, 10, ''B-LAMA'', 10, DATE ''2020-01-01'')');
PERFORM pg_temp.uji('3 Stok', 'jumlah 0 ditolak', 'SK002', NULL,
  'SELECT sp_tambah_stok(1, 1, 10, ''B-X'', 0, DATE ''2027-12-01'')');
PERFORM pg_temp.uji('3 Stok', 'obat milik klinik lain', 'SK001', NULL,
  'SELECT sp_tambah_stok(1, 17, 10, ''B-X'', 5, DATE ''2027-12-01'')');
PERFORM pg_temp.uji('3 Stok', 'kasir tidak boleh menambah stok', 'SK006', NULL,
  'SELECT sp_tambah_stok(1, 1, 6, ''B-X'', 5, DATE ''2027-12-01'')');
PERFORM pg_temp.uji_ok('3 Stok', 'terima batch A obat 1 (10 tablet, kedaluwarsa 2027-03-01)',
  'SELECT sp_tambah_stok(1, 1, 10, ''A'', 10, DATE ''2027-03-01'')', 'sA');
PERFORM pg_temp.uji_ok('3 Stok', 'terima batch B obat 1 (20 tablet, kedaluwarsa 2027-01-01, lebih cepat)',
  'SELECT sp_tambah_stok(1, 1, 10, ''B'', 20, DATE ''2027-01-01'')', 'sB');
PERFORM pg_temp.uji_ok('3 Stok', 'batch yang sama ditambahkan ke baris yang ada (tidak ganda)',
  'SELECT sp_tambah_stok(1, 1, 10, ''A'', 0 + 5, DATE ''2027-03-01'')');
PERFORM pg_temp.tegas('3 Stok', 'batch A kini 15 dan tidak ada baris ganda',
  'SELECT (SELECT jumlah FROM stok_obat WHERE id_stok = pg_temp.c(''sA'')) = 15
      AND (SELECT COUNT(*) FROM stok_obat WHERE id_klinik = 1 AND id_obat = 1 AND no_batch = ''A'') = 1');
-- batch kedaluwarsa (disisipkan langsung): tidak boleh dipakai
INSERT INTO stok_obat (id_klinik, id_obat, no_batch, jumlah, tgl_masuk, tgl_kedaluwarsa)
VALUES (1, 1, 'EXP', 100, DATE '2026-01-01', DATE '2026-11-01');
-- stok total obat 1 yang dapat dipakai: 15 + 20 = 35

PERFORM pg_temp.uji('3 Resep', 'resep oleh akun bukan dokter', 'SK006', NULL,
  'SELECT sp_buat_resep(1, pg_temp.c(''rm1''), 1, 5, ''[{"id_obat":1,"jumlah":1,"dosis":"a","aturan_pakai":"b"}]'')');
PERFORM pg_temp.uji('3 Resep', 'resep tanpa item', 'SK002', NULL,
  'SELECT sp_buat_resep(1, pg_temp.c(''rm1''), 1, 7, ''[]'')');
PERFORM pg_temp.uji('3 Resep', 'obat ganda dalam satu resep', 'SK002', '%lebih dari sekali%',
  'SELECT sp_buat_resep(1, pg_temp.c(''rm1''), 1, 7, ''[{"id_obat":1,"jumlah":1,"dosis":"a","aturan_pakai":"b"},{"id_obat":1,"jumlah":2,"dosis":"a","aturan_pakai":"b"}]'')');
PERFORM pg_temp.uji('3 Resep', 'obat milik klinik lain', 'SK002', NULL,
  'SELECT sp_buat_resep(1, pg_temp.c(''rm1''), 1, 7, ''[{"id_obat":17,"jumlah":1,"dosis":"a","aturan_pakai":"b"}]'')');
PERFORM pg_temp.uji('3 Resep', 'jumlah 0 atau dosis kosong', 'SK002', NULL,
  'SELECT sp_buat_resep(1, pg_temp.c(''rm1''), 1, 7, ''[{"id_obat":1,"jumlah":0,"dosis":"a","aturan_pakai":"b"}]'')');
PERFORM pg_temp.uji('3 Resep', 'rekam medis tidak ada', 'SK001', NULL,
  'SELECT sp_buat_resep(1, 999999, 1, 7, ''[{"id_obat":1,"jumlah":1,"dosis":"a","aturan_pakai":"b"}]'')');
PERFORM pg_temp.uji_ok('3 Resep', 'resep: paracetamol 25 + amoxicillin 5 (amoxicillin belum ada stok)',
  'SELECT sp_buat_resep(1, pg_temp.c(''rm1''), 1, 7, ''[{"id_obat":1,"jumlah":25,"dosis":"500 mg","aturan_pakai":"3x1 sesudah makan"},{"id_obat":4,"jumlah":5,"dosis":"500 mg","aturan_pakai":"3x1"}]'')', 'rs1');
PERFORM pg_temp.tegas('3 Resep', 'resep berstatus menunggu dengan 2 baris obat; tampil di antrian farmasi',
  'SELECT (SELECT status_resep FROM resep WHERE id_resep = pg_temp.c(''rs1'')) = ''menunggu''
      AND (SELECT COUNT(*) FROM detail_resep WHERE id_resep = pg_temp.c(''rs1'')) = 2
      AND (SELECT jumlah_item FROM v_antrian_farmasi WHERE id_resep = pg_temp.c(''rs1'')) = 2');

-- ======================= 4. PENYERAHAN OBAT (atomik, FEFO) =======================
PERFORM pg_temp.uji('4 Penyerahan', 'penyerahan oleh kasir ditolak', 'SK006', NULL,
  'SELECT * FROM sp_serahkan_obat(1, pg_temp.c(''rs1''), 6)');
PERFORM pg_temp.uji('4 Penyerahan', 'stok amoxicillin kurang: seluruh penyerahan dibatalkan', 'SK003', '%Amoxicillin%',
  'SELECT * FROM sp_serahkan_obat(1, pg_temp.c(''rs1''), 10)');
PERFORM pg_temp.tegas('4 Penyerahan', 'atomik: stok paracetamol utuh, resep tetap menunggu, tanpa penyerahan',
  'SELECT (SELECT jumlah FROM stok_obat WHERE id_stok = pg_temp.c(''sA'')) = 15
      AND (SELECT jumlah FROM stok_obat WHERE id_stok = pg_temp.c(''sB'')) = 20
      AND (SELECT status_resep FROM resep WHERE id_resep = pg_temp.c(''rs1'')) = ''menunggu''
      AND (SELECT COUNT(*) FROM penyerahan_obat WHERE id_klinik = 1) = 0');
-- Terima amoxicillin: 3 + 3 + 4 = 10 pada dua batch (cukup 5), batch kedaluwarsa lebih awal dahulu
PERFORM pg_temp.uji_ok('4 Penyerahan', 'terima amoxicillin batch C (3) dan D (10)',
  'SELECT sp_tambah_stok(1, 4, 10, ''C'', 3, DATE ''2027-02-01''), sp_tambah_stok(1, 4, 10, ''D'', 10, DATE ''2027-09-01'')');
PERFORM pg_temp.uji_ok('4 Penyerahan', 'serahkan resep 1 (FEFO, lintas batch)',
  'SELECT o_id_penyerahan FROM sp_serahkan_obat(1, pg_temp.c(''rs1''), 10) LIMIT 1');
PERFORM pg_temp.tegas('4 Penyerahan', 'FEFO paracetamol: batch B (cepat) habis 20, batch A tinggal 10; batch kedaluwarsa tidak tersentuh',
  'SELECT (SELECT jumlah FROM stok_obat WHERE id_stok = pg_temp.c(''sB'')) = 0
      AND (SELECT jumlah FROM stok_obat WHERE id_stok = pg_temp.c(''sA'')) = 10
      AND (SELECT jumlah FROM stok_obat WHERE id_klinik = 1 AND no_batch = ''EXP'') = 100');
PERFORM pg_temp.tegas('4 Penyerahan', 'FEFO amoxicillin: batch C habis 3, batch D berkurang 2 (sisa 8)',
  'SELECT (SELECT jumlah FROM stok_obat WHERE id_klinik = 1 AND no_batch = ''C'') = 0
      AND (SELECT jumlah FROM stok_obat WHERE id_klinik = 1 AND no_batch = ''D'') = 8');
PERFORM pg_temp.tegas('4 Penyerahan', '4 baris penyerahan (B, A, C, D), jumlah sesuai resep, resep berstatus diserahkan',
  'SELECT (SELECT COUNT(*) FROM penyerahan_obat WHERE id_klinik = 1) = 4
      AND (SELECT SUM(jumlah) FROM penyerahan_obat WHERE id_klinik = 1) = 30
      AND (SELECT status_resep FROM resep WHERE id_resep = pg_temp.c(''rs1'')) = ''diserahkan''');
PERFORM pg_temp.uji('4 Penyerahan', 'resep yang sudah diserahkan tidak dapat diserahkan lagi', 'SK002', NULL,
  'SELECT * FROM sp_serahkan_obat(1, pg_temp.c(''rs1''), 10)');
PERFORM pg_temp.uji('4 Penyerahan', 'penyerahan_obat append-only (tidak dapat diubah)', 'P0001', '%append-only%',
  'UPDATE penyerahan_obat SET jumlah = 1 WHERE id_klinik = 1');

-- ======================= 5. TAGIHAN & PEMBAYARAN =======================
PERFORM pg_temp.uji('5 Tagihan', 'layanan milik klinik lain', 'SK002', NULL,
  'SELECT sp_buat_tagihan(1, pg_temp.c(''k1''), 6, ''[{"id_layanan":17,"qty":1}]'')');
PERFORM pg_temp.uji('5 Tagihan', 'qty 0 ditolak', 'SK002', NULL,
  'SELECT sp_buat_tagihan(1, pg_temp.c(''k1''), 6, ''[{"id_layanan":1,"qty":0}]'')');
PERFORM pg_temp.uji('5 Tagihan', 'apoteker tidak boleh membuat tagihan', 'SK006', NULL,
  'SELECT sp_buat_tagihan(1, pg_temp.c(''k1''), 10, ''[{"id_layanan":1,"qty":1}]'')');
PERFORM pg_temp.uji('5 Tagihan', 'tagihan kosong (kunjungan Rabu tanpa layanan/obat)', 'SK002', '%kosong%',
  'SELECT sp_buat_tagihan(1, pg_temp.c(''k3''), 6, ''[]'')');
PERFORM pg_temp.uji_ok('5 Tagihan', 'tagihan kunjungan 1: konsultasi + cek gula (2 layanan) + obat otomatis',
  'SELECT sp_buat_tagihan(1, pg_temp.c(''k1''), 6, ''[{"id_layanan":1,"qty":1},{"id_layanan":10,"qty":1}]'')', 't1');
-- 50000 + 25000 + 25*600 (15000) + 5*1800 (9000) = 99000
PERFORM pg_temp.tegas('5 Tagihan', 'total = 99.000 dan sama dengan jumlah subtotal (4 baris)',
  'SELECT t.total = 99000 AND t.status_tagihan = ''belum lunas''
      AND (SELECT SUM(subtotal) FROM detail_tagihan WHERE id_tagihan = t.id_tagihan) = t.total
      AND (SELECT COUNT(*) FROM detail_tagihan WHERE id_tagihan = t.id_tagihan) = 4
    FROM tagihan t WHERE t.id_tagihan = pg_temp.c(''t1'')');
PERFORM pg_temp.uji('5 Tagihan', 'kunjungan yang sama ditagih dua kali', 'SK002', '%sudah memiliki tagihan%',
  'SELECT sp_buat_tagihan(1, pg_temp.c(''k1''), 6, ''[{"id_layanan":1,"qty":1}]'')');
PERFORM pg_temp.tegas('5 Tagihan', 'view piutang: sisa 99.000, belum ada pembayaran',
  'SELECT sisa = 99000 AND terbayar = 0 FROM v_laporan_tagihan_belum_lunas WHERE id_tagihan = pg_temp.c(''t1'')');

PERFORM pg_temp.uji('5 Bayar', 'jumlah 0 ditolak', 'SK002', NULL,
  'SELECT * FROM sp_catat_pembayaran(1, pg_temp.c(''t1''), 6, 0, ''tunai'')');
PERFORM pg_temp.uji('5 Bayar', 'dokter tidak boleh menerima pembayaran', 'SK006', NULL,
  'SELECT * FROM sp_catat_pembayaran(1, pg_temp.c(''t1''), 7, 1000, ''tunai'')');
PERFORM pg_temp.uji('5 Bayar', 'metode bayar tidak valid ditolak CHECK', '23514', NULL,
  'SELECT * FROM sp_catat_pembayaran(1, pg_temp.c(''t1''), 6, 1000, ''cek'')');
PERFORM pg_temp.uji('5 Bayar', 'melebihi total tagihan', 'SK005', NULL,
  'SELECT * FROM sp_catat_pembayaran(1, pg_temp.c(''t1''), 6, 99001, ''tunai'')');
PERFORM pg_temp.uji('5 Bayar', 'tagihan tidak ditemukan / milik klinik lain', 'SK001', NULL,
  'SELECT * FROM sp_catat_pembayaran(2, 999999, 14, 1000, ''tunai'')');
PERFORM pg_temp.uji_ok('5 Bayar', 'cicilan pertama 40.000 tunai',
  'SELECT o_id_pembayaran FROM sp_catat_pembayaran(1, pg_temp.c(''t1''), 6, 40000, ''tunai'')', 'by1');
PERFORM pg_temp.tegas('5 Bayar', 'status tetap belum lunas; sisa di view = 59.000',
  'SELECT (SELECT status_tagihan FROM tagihan WHERE id_tagihan = pg_temp.c(''t1'')) = ''belum lunas''
      AND (SELECT sisa FROM v_laporan_tagihan_belum_lunas WHERE id_tagihan = pg_temp.c(''t1'')) = 59000');
PERFORM pg_temp.uji('5 Bayar', 'cicilan melebihi sisa (59.000)', 'SK005', NULL,
  'SELECT * FROM sp_catat_pembayaran(1, pg_temp.c(''t1''), 6, 59001, ''QRIS'')');
PERFORM pg_temp.uji_ok('5 Bayar', 'pelunasan 59.000 QRIS',
  'SELECT o_id_pembayaran FROM sp_catat_pembayaran(1, pg_temp.c(''t1''), 6, 59000, ''QRIS'')');
PERFORM pg_temp.tegas('5 Bayar', 'tagihan otomatis lunas dan hilang dari view piutang',
  'SELECT (SELECT status_tagihan FROM tagihan WHERE id_tagihan = pg_temp.c(''t1'')) = ''lunas''
      AND NOT EXISTS (SELECT 1 FROM v_laporan_tagihan_belum_lunas WHERE id_tagihan = pg_temp.c(''t1''))');
PERFORM pg_temp.uji('5 Bayar', 'tagihan lunas tidak dapat dibayar lagi', 'SK002', NULL,
  'SELECT * FROM sp_catat_pembayaran(1, pg_temp.c(''t1''), 6, 1000, ''tunai'')');
PERFORM pg_temp.uji('5 Bayar', 'pembayaran append-only (tidak dapat dihapus)', 'P0001', '%append-only%',
  'DELETE FROM pembayaran WHERE id_klinik = 1');

-- ======================= 6. ISI VIEW LAPORAN =======================
PERFORM pg_temp.tegas('6 View', 'kunjungan harian Senin: 2 total, 1 selesai, 1 batal, 1 BPJS, 1 online',
  'SELECT total_kunjungan = 2 AND selesai = 1 AND batal = 1 AND penjamin_bpjs = 1 AND online = 1
    FROM v_laporan_kunjungan_harian WHERE id_klinik = 1 AND tanggal = DATE ''2026-11-23''');
PERFORM pg_temp.tegas('6 View', 'kinerja dokter 2026-11: dr. Hendra 3 kunjungan (1 selesai, 1 batal)',
  'SELECT total_kunjungan = 3 AND selesai = 1 AND batal = 1
    FROM v_laporan_kinerja_dokter WHERE id_klinik = 1 AND bulan = ''2026-11'' AND id_tenaga_medis = 1');
PERFORM pg_temp.tegas('6 View', 'diagnosis bulanan: ISPA akut = 1',
  'SELECT jumlah_kasus = 1 FROM v_laporan_diagnosis_bulanan WHERE id_klinik = 1 AND bulan = ''2026-11'' AND diagnosis = ''ISPA akut''');
PERFORM pg_temp.tegas('6 View', 'pendapatan bulanan: tunai 40.000, QRIS 59.000, total 99.000',
  'SELECT tunai = 40000 AND qris = 59000 AND total_diterima = 99000 AND jumlah_transaksi = 2
    FROM v_laporan_pendapatan_bulanan WHERE id_klinik = 1
     AND bulan = to_char(now() AT TIME ZONE ''Asia/Jakarta'', ''YYYY-MM'')');
PERFORM pg_temp.tegas('6 View', 'pendapatan harian = 2 baris (tunai dan QRIS)',
  'SELECT COUNT(*) = 2 AND SUM(total_diterima) = 99000 FROM v_laporan_pendapatan_harian WHERE id_klinik = 1');
PERFORM pg_temp.tegas('6 View', 'pendapatan per item: layanan 75.000 + obat 24.000',
  'SELECT SUM(total_nilai) FILTER (WHERE sumber = ''layanan'') = 75000 AND SUM(total_nilai) FILTER (WHERE sumber = ''obat'') = 24000
    FROM v_laporan_pendapatan_per_item WHERE id_klinik = 1');
PERFORM pg_temp.tegas('6 View', 'stok obat 1: tersedia 10 (menipis), kedaluwarsa 100, kedaluwarsa terdekat = batch A',
  'SELECT stok_tersedia = 10 AND stok_kedaluwarsa = 100 AND status_stok = ''menipis'' AND kedaluwarsa_terdekat = DATE ''2027-03-01''
    FROM v_laporan_stok_obat WHERE id_klinik = 1 AND id_obat = 1');
PERFORM pg_temp.tegas('6 View', 'obat tanpa stok berstatus habis',
  'SELECT status_stok = ''habis'' FROM v_laporan_stok_obat WHERE id_klinik = 1 AND id_obat = 2');
PERFORM pg_temp.tegas('6 View', 'batch EXP muncul di daftar kedaluwarsa',
  'SELECT status_batch = ''kedaluwarsa'' AND jumlah = 100 FROM v_laporan_stok_kedaluwarsa WHERE id_klinik = 1 AND no_batch = ''EXP''');
PERFORM pg_temp.tegas('6 View', 'obat terlaris: paracetamol 25, amoxicillin 5',
  'SELECT (SELECT total_diserahkan FROM v_laporan_obat_terlaris WHERE id_klinik = 1 AND id_obat = 1) = 25
      AND (SELECT total_diserahkan FROM v_laporan_obat_terlaris WHERE id_klinik = 1 AND id_obat = 4) = 5');
PERFORM pg_temp.tegas('6 View', 'pasien baru bulanan klinik 1 terisi',
  'SELECT SUM(pasien_baru) = 12 FROM v_laporan_pasien_baru_bulanan WHERE id_klinik = 1');
PERFORM pg_temp.tegas('6 View', 'tidak ada kebocoran antar-klinik: klinik 2 tanpa data transaksi',
  'SELECT NOT EXISTS (SELECT 1 FROM v_laporan_kunjungan_harian WHERE id_klinik = 2)
      AND NOT EXISTS (SELECT 1 FROM v_laporan_pendapatan_harian WHERE id_klinik = 2)');

-- ======================= 7. AUDIT LOG =======================
PERFORM pg_temp.tegas('7 Audit', 'aksi tercatat dengan klinik dan pelaku yang benar',
  'SELECT COUNT(*) >= 15 AND COUNT(*) FILTER (WHERE aksi = ''tambah'' AND entitas = ''kunjungan'') = 3
      AND COUNT(*) FILTER (WHERE entitas = ''pembayaran'') = 2
    FROM audit_log WHERE id_klinik = 1');
PERFORM pg_temp.uji('7 Audit', 'audit_log append-only (tidak dapat diubah)', 'P0001', '%append-only%',
  'UPDATE audit_log SET entitas = ''x'' WHERE id_klinik = 1');

-- ======================= 8. LANGGANAN SAAS =======================
PERFORM pg_temp.uji('8 Langganan', 'format periode salah', 'SK002', NULL,
  'SELECT sp_terbitkan_tagihan_langganan(''2026-13'')');
PERFORM pg_temp.uji('8 Langganan', 'hari jatuh tempo di luar 1-28', 'SK002', NULL,
  'SELECT sp_terbitkan_tagihan_langganan(''2026-11'', 31)');
PERFORM pg_temp.tegas('8 Langganan', 'periode 2023-05 hanya untuk klinik 1 (klinik lain belum bergabung)',
  'SELECT sp_terbitkan_tagihan_langganan(''2023-05'') = 1');
PERFORM pg_temp.tegas('8 Langganan', 'periode 2026-11: 4 klinik aktif (klinik 5 ditangguhkan dilewati)',
  'SELECT sp_terbitkan_tagihan_langganan(''2026-11'') = 4');
PERFORM pg_temp.tegas('8 Langganan', 'dijalankan ulang tidak membuat tagihan ganda',
  'SELECT sp_terbitkan_tagihan_langganan(''2026-11'') = 0');
PERFORM pg_temp.tegas('8 Langganan', 'jumlah = harga paket; jatuh tempo tanggal 10',
  'SELECT t.jumlah = p.harga_bulanan AND t.tgl_jatuh_tempo = DATE ''2026-11-10'' AND t.status_bayar = ''belum dibayar''
    FROM tagihan_langganan t JOIN klinik k USING (id_klinik) JOIN paket_langganan p USING (id_paket)
    WHERE t.id_klinik = 3 AND t.periode = ''2026-11''');
PERFORM pg_temp.tegas('8 Langganan', 'tandai terlambat per 2026-12-01: 5 tagihan (4 + 1 lama)',
  'SELECT sp_tandai_langganan_terlambat(DATE ''2026-12-01'') = 5');
PERFORM pg_temp.tegas('8 Langganan', 'view menunggak memuat 5 tagihan, hari terlambat benar untuk klinik 3',
  'SELECT (SELECT COUNT(*) FROM v_platform_tagihan_menunggak) = 5
      AND (SELECT status_bayar FROM v_platform_tagihan_menunggak WHERE id_klinik = 3 AND periode = ''2026-11'') = ''terlambat''');
PERFORM pg_temp.uji('8 Langganan', 'bayar tanpa referensi gateway', 'SK002', NULL,
  'SELECT sp_bayar_tagihan_langganan((SELECT id_tagihan_langganan FROM tagihan_langganan WHERE id_klinik = 3 AND periode = ''2026-11''), '' '')');
PERFORM pg_temp.uji_ok('8 Langganan', 'bayar tagihan klinik 3 via gateway',
  'SELECT sp_bayar_tagihan_langganan((SELECT id_tagihan_langganan FROM tagihan_langganan WHERE id_klinik = 3 AND periode = ''2026-11''), ''PG-TRX-0001'')');
PERFORM pg_temp.uji('8 Langganan', 'bayar dua kali', 'SK002', NULL,
  'SELECT sp_bayar_tagihan_langganan((SELECT id_tagihan_langganan FROM tagihan_langganan WHERE id_klinik = 3 AND periode = ''2026-11''), ''PG-TRX-0002'')');
PERFORM pg_temp.tegas('8 Langganan', 'ringkasan platform klinik 3: 1 dibayar, tunggakan = 0',
  'SELECT dibayar = 1 AND total_tunggakan = 0 AND total_dibayar = harga_bulanan FROM v_platform_langganan_klinik WHERE id_klinik = 3');
PERFORM pg_temp.tegas('8 Langganan', 'ringkasan platform klinik 1: 2 terlambat, tunggakan = harga paket x 2',
  'SELECT terlambat = 2 AND total_tunggakan = harga_bulanan * 2 FROM v_platform_langganan_klinik WHERE id_klinik = 1');

END
$uji$;

-- ============================================================
-- HASIL
-- ============================================================
SELECT no, kelompok, deskripsi, diharapkan, diperoleh, status
FROM hasil_uji WHERE status <> 'LULUS' ORDER BY no;

SELECT kelompok, COUNT(*) AS jumlah_uji,
       COUNT(*) FILTER (WHERE status = 'LULUS') AS lulus,
       COUNT(*) FILTER (WHERE status = 'GAGAL') AS gagal
FROM hasil_uji GROUP BY kelompok ORDER BY MIN(no);

SELECT COUNT(*) AS total_uji,
       COUNT(*) FILTER (WHERE status = 'LULUS') AS lulus,
       COUNT(*) FILTER (WHERE status = 'GAGAL') AS gagal
FROM hasil_uji;

ROLLBACK;
