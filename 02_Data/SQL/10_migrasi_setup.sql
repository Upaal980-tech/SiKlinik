-- =====================================================================
-- SiKlinik · 10_migrasi_setup.sql
-- Migrasi data dari spreadsheet/buku register lama (Database +QA, Fase F)
-- DBMS        : PostgreSQL 14+ · jalankan SETELAH siklinik_skema_fisik.sql
--               (+ siklinik_prosedur.sql dan siklinik_view_laporan.sql bila dipakai)
-- Prinsip     : semua objek migrasi ada di schema "migrasi", terpisah dari schema
--               public, sehingga ERD 3NF (19 tabel) tidak berubah. Setelah cut-over
--               selesai dan diarsipkan, schema ini boleh dihapus:
--               DROP SCHEMA migrasi CASCADE;
-- Multi-tenant: satu batch = satu klinik (parameter -v klinik=<id_klinik> di 12_).
-- Aman dijalankan ulang (idempoten): pemetaan di-reset, riwayat batch dipertahankan.
-- =====================================================================
BEGIN;
SET TIME ZONE 'Asia/Jakarta';

CREATE SCHEMA IF NOT EXISTS migrasi;

-- ---------------------------------------------------------------------
-- 1. STAGING: salinan mentah buku register kunjungan lama, SEMUA kolom TEXT.
--    Satu baris = satu kunjungan dengan satu layanan. Tanpa constraint: staging
--    harus menerima data kotor apa adanya; pembersihan dan penolakan dilakukan
--    di 12_migrasi_jalankan.sql. Kolom = ASUMSI format buku lama (sesuaikan
--    dengan berkas asli klinik bila berbeda).
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS migrasi.stg_register_lama (
  no_lama        TEXT,   -- nomor urut baris di buku lama (kunci jejak)
  no_rm_lama     TEXT,   -- nomor rekam medis lama (tidak dipakai sebagai no_rm baru)
  nama           TEXT,
  nik            TEXT,
  jenis_kelamin  TEXT,
  tgl_lahir      TEXT,
  alamat         TEXT,
  no_telepon     TEXT,
  no_bpjs        TEXT,
  tgl_kunjungan  TEXT,
  dokter         TEXT,   -- nama dokter/bidan penulis di buku, bervariasi
  penjamin       TEXT,   -- Umum | BPJS | Asuransi
  keluhan        TEXT,
  diagnosis      TEXT,
  tindakan       TEXT,
  layanan        TEXT,
  qty            TEXT,
  harga_satuan   TEXT,
  status_bayar   TEXT,   -- Lunas | Belum | Batal
  tgl_bayar      TEXT,
  jumlah_bayar   TEXT,
  metode_bayar   TEXT    -- Tunai | Transfer | QRIS | Kartu
);

-- ---------------------------------------------------------------------
-- 2. PEMETAAN nilai lama -> nilai baku (alias ditulis huruf kecil, tanpa spasi ujung).
--    Nama dokter/layanan resmi dicocokkan ke tenaga_medis.nama / layanan.nama_layanan
--    milik klinik yang dimigrasi (saat 12_ dijalankan), jadi tidak terikat id tertentu.
--    Nama resmi yang ditulis persis juga dikenali tanpa perlu alias.
--    Contoh di bawah untuk Klinik Pratama Sehat Sentosa (id_klinik = 1);
--    klinik lain: tambahkan alias miliknya di sini.
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS migrasi.map_dokter, migrasi.map_layanan, migrasi.map_penjamin, migrasi.map_metode;
CREATE TABLE migrasi.map_dokter   (alias TEXT PRIMARY KEY, nama_tenaga  TEXT NOT NULL);
CREATE TABLE migrasi.map_layanan  (alias TEXT PRIMARY KEY, nama_layanan TEXT NOT NULL);
CREATE TABLE migrasi.map_penjamin (alias TEXT PRIMARY KEY, jenis_penjamin TEXT NOT NULL CHECK (jenis_penjamin IN ('umum','BPJS','asuransi')));
CREATE TABLE migrasi.map_metode   (alias TEXT PRIMARY KEY, metode_bayar   TEXT NOT NULL CHECK (metode_bayar IN ('tunai','transfer','QRIS','kartu')));

INSERT INTO migrasi.map_dokter (alias, nama_tenaga) VALUES
  ('dr hendra','dr. Hendra Wijaya'), ('dr. hendra','dr. Hendra Wijaya'), ('dr hendra w','dr. Hendra Wijaya'), ('hendra','dr. Hendra Wijaya'),
  ('dr maya','dr. Maya Kusuma'), ('dr. maya','dr. Maya Kusuma'), ('dr maya k','dr. Maya Kusuma'), ('maya','dr. Maya Kusuma'),
  ('drg gita','drg. Gita Permatasari'), ('drg. gita','drg. Gita Permatasari'), ('gita','drg. Gita Permatasari'),
  ('bd lestari','Bd. Lestari Handayani, S.Tr.Keb'), ('bidan lestari','Bd. Lestari Handayani, S.Tr.Keb'), ('bd. lestari','Bd. Lestari Handayani, S.Tr.Keb');

INSERT INTO migrasi.map_layanan (alias, nama_layanan) VALUES
  ('konsul umum','Konsultasi Dokter Umum'), ('konsultasi umum','Konsultasi Dokter Umum'), ('periksa dokter umum','Konsultasi Dokter Umum'),
  ('konsul gigi','Konsultasi Dokter Gigi'), ('periksa gigi','Konsultasi Dokter Gigi'),
  ('anc','Pemeriksaan Kehamilan (ANC)'), ('periksa hamil','Pemeriksaan Kehamilan (ANC)'),
  ('imunisasi','Imunisasi Dasar'),
  ('kb suntik','KB Suntik 3 Bulan'), ('suntik kb','KB Suntik 3 Bulan'),
  ('jahit luka','Jahit Luka (per 5 jahitan)'), ('hecting','Jahit Luka (per 5 jahitan)'),
  ('ganti verban','Ganti Perban'), ('rawat luka','Ganti Perban'),
  ('nebu','Nebulizer'), ('uap','Nebulizer'),
  ('suntik im','Suntik Intramuskular'), ('injeksi im','Suntik Intramuskular'),
  ('gula darah','Cek Gula Darah'), ('gds','Cek Gula Darah'),
  ('kolesterol','Cek Kolesterol'), ('asam urat','Cek Asam Urat'),
  ('tensi','Pengukuran Tekanan Darah'), ('cek tensi','Pengukuran Tekanan Darah'),
  ('surat sehat','Surat Keterangan Sehat'), ('skd','Surat Keterangan Sehat'),
  ('cabut gigi','Cabut Gigi'), ('tambal gigi','Tambal Gigi');

INSERT INTO migrasi.map_penjamin (alias, jenis_penjamin) VALUES
  ('umum','umum'), ('pribadi','umum'), ('bayar sendiri','umum'), ('tunai','umum'),
  ('bpjs','BPJS'), ('bpjs kesehatan','BPJS'), ('jkn','BPJS'),
  ('asuransi','asuransi'), ('swasta','asuransi'), ('inhealth','asuransi');

INSERT INTO migrasi.map_metode (alias, metode_bayar) VALUES
  ('tunai','tunai'), ('cash','tunai'),
  ('transfer','transfer'), ('tf','transfer'), ('bank','transfer'),
  ('qris','QRIS'), ('qr','QRIS'),
  ('kartu','kartu'), ('debit','kartu'), ('kredit','kartu');

-- ---------------------------------------------------------------------
-- 3. AUDIT: batch, jejak (ID lama -> ID baru), tolak (baris yang tidak masuk)
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS migrasi.batch (
  batch_id        VARCHAR(30) PRIMARY KEY,
  id_klinik       BIGINT      NOT NULL REFERENCES public.klinik (id_klinik),
  dijalankan_pada TIMESTAMPTZ NOT NULL DEFAULT now(),
  dijalankan_oleh TEXT        NOT NULL DEFAULT current_user,
  baris_sumber    INT         NOT NULL,
  baris_masuk     INT         NOT NULL,
  baris_ditolak   INT         NOT NULL,
  dibatalkan_pada TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS migrasi.jejak (
  batch_id     VARCHAR(30) NOT NULL REFERENCES migrasi.batch,
  no_lama      TEXT        NOT NULL,
  id_pasien    BIGINT      NOT NULL,
  pasien_baru  BOOLEAN     NOT NULL,      -- FALSE = memakai pasien yang sudah ada (cocok NIK)
  id_kunjungan BIGINT      NOT NULL,
  no_rm_lama   TEXT,                      -- nomor RM di buku lama, untuk pelacakan
  catatan      TEXT,                      -- penyesuaian otomatis yang perlu diketahui staf
  PRIMARY KEY (batch_id, no_lama)
);

CREATE TABLE IF NOT EXISTS migrasi.tolak (
  batch_id   VARCHAR(30) NOT NULL REFERENCES migrasi.batch,
  no_lama    TEXT,
  alasan     TEXT NOT NULL,                -- bisa memuat beberapa alasan, dipisah "; "
  baris_asli TEXT                          -- seluruh baris sumber (data sudah anonim), untuk diperbaiki manual
);

-- ---------------------------------------------------------------------
-- 4. FUNGSI BANTU
-- ---------------------------------------------------------------------
-- Parameter batch/klinik yang diset 12_migrasi_jalankan.sql lewat set_config
CREATE OR REPLACE FUNCTION migrasi.batch_aktif()  RETURNS TEXT   LANGUAGE sql STABLE AS $$ SELECT current_setting('migrasi.batch') $$;
CREATE OR REPLACE FUNCTION migrasi.klinik_aktif() RETURNS BIGINT LANGUAGE sql STABLE AS $$ SELECT current_setting('migrasi.klinik')::bigint $$;

-- Tanggal: terima dd/mm/yyyy, dd-mm-yyyy, yyyy-mm-dd; selain itu NULL.
CREATE OR REPLACE FUNCTION migrasi.parse_tgl(t TEXT) RETURNS DATE
LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE s TEXT := btrim(coalesce(t,'')); m TEXT[]; d DATE;
BEGIN
  IF s ~ '^\d{4}-\d{1,2}-\d{1,2}$' THEN
    m := regexp_match(s, '^(\d{4})-(\d{1,2})-(\d{1,2})$');  d := make_date(m[1]::int, m[2]::int, m[3]::int);
  ELSIF s ~ '^\d{1,2}[/-]\d{1,2}[/-]\d{4}$' THEN
    m := regexp_match(s, '^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$'); d := make_date(m[3]::int, m[2]::int, m[1]::int);
  ELSE
    RETURN NULL;
  END IF;
  IF d < DATE '1900-01-01' THEN RETURN NULL; END IF;     -- 00/00/0000 dan sejenisnya
  RETURN d;
EXCEPTION WHEN OTHERS THEN RETURN NULL;                  -- tanggal mustahil, mis. 31/02/2026 atau bulan 00
END $$;

-- No telepon: buang selain angka; +62/62 -> 0; hasil harus berformat seluler 08xx (10-13 digit), selain itu NULL.
CREATE OR REPLACE FUNCTION migrasi.bersih_hp(t TEXT) RETURNS VARCHAR
LANGUAGE sql IMMUTABLE AS $$
  SELECT CASE WHEN h ~ '^08[0-9]{8,11}$' THEN h END::VARCHAR
  FROM (SELECT CASE WHEN d LIKE '62%' THEN '0' || substr(d, 3) ELSE d END AS h
        FROM (SELECT regexp_replace(coalesce(t,''), '\D', '', 'g') AS d) x) y
$$;

-- ---------------------------------------------------------------------
-- 5. ROLLBACK satu batch (hanya baris yang dibuat batch itu, berdasarkan jejak)
--    Pakai: CALL migrasi.sp_rollback_batch('MIG-2026-01');
--    pembayaran bersifat append-only (trigger menolak DELETE), jadi prosedur ini
--    mematikan triggernya SEKEDAR di dalam transaksi pembatalan lalu menyalakannya
--    kembali; karena itu harus dijalankan oleh pemilik tabel/admin DB. Jejak
--    audit_log (append-only) tidak dihapus: pembatalan dicatat sebagai baris baru.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE migrasi.sp_rollback_batch(p_batch VARCHAR)
LANGUAGE plpgsql AS $$
DECLARE v_klinik BIGINT; v_admin BIGINT; v_n INT;
BEGIN
  SELECT id_klinik INTO v_klinik FROM migrasi.batch WHERE batch_id = p_batch AND dibatalkan_pada IS NULL;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Batch % tidak ada atau sudah dibatalkan', p_batch;
  END IF;

  ALTER TABLE public.pembayaran DISABLE TRIGGER trg_pembayaran_append_only;
  -- urutan anak -> induk
  DELETE FROM public.pembayaran WHERE id_klinik = v_klinik AND id_tagihan IN
    (SELECT t.id_tagihan FROM public.tagihan t JOIN migrasi.jejak j ON j.id_kunjungan = t.id_kunjungan WHERE j.batch_id = p_batch);
  ALTER TABLE public.pembayaran ENABLE TRIGGER trg_pembayaran_append_only;

  DELETE FROM public.detail_tagihan WHERE id_klinik = v_klinik AND id_tagihan IN
    (SELECT t.id_tagihan FROM public.tagihan t JOIN migrasi.jejak j ON j.id_kunjungan = t.id_kunjungan WHERE j.batch_id = p_batch);
  DELETE FROM public.tagihan     WHERE id_klinik = v_klinik AND id_kunjungan IN (SELECT id_kunjungan FROM migrasi.jejak WHERE batch_id = p_batch);
  DELETE FROM public.rekam_medis WHERE id_klinik = v_klinik AND id_kunjungan IN (SELECT id_kunjungan FROM migrasi.jejak WHERE batch_id = p_batch);
  DELETE FROM public.kunjungan   WHERE id_klinik = v_klinik AND id_kunjungan IN (SELECT id_kunjungan FROM migrasi.jejak WHERE batch_id = p_batch);
  -- pasien baru dari batch ini (pasien lama yang hanya dipakai ulang tidak disentuh)
  DELETE FROM public.pasien p WHERE p.id_klinik = v_klinik
    AND p.id_pasien IN (SELECT id_pasien FROM migrasi.jejak WHERE batch_id = p_batch AND pasien_baru)
    AND NOT EXISTS (SELECT 1 FROM public.kunjungan k WHERE k.id_klinik = p.id_klinik AND k.id_pasien = p.id_pasien);
  GET DIAGNOSTICS v_n = ROW_COUNT;

  DELETE FROM migrasi.jejak WHERE batch_id = p_batch;
  UPDATE migrasi.batch SET dibatalkan_pada = now() WHERE batch_id = p_batch;

  SELECT min(id_akun) INTO v_admin FROM public.akun_pengguna
   WHERE id_klinik = v_klinik AND peran = 'admin klinik' AND status_akun = 'aktif';
  IF v_admin IS NOT NULL THEN
    INSERT INTO public.audit_log (id_klinik, id_akun, aksi, entitas, id_entitas, alamat_ip)
    VALUES (v_klinik, v_admin, 'hapus', left('migrasi:' || p_batch, 50), NULL, '0.0.0.0');
  END IF;
  RAISE NOTICE 'Batch % dibatalkan: % pasien baru dihapus', p_batch, v_n;
END $$;

COMMIT;
