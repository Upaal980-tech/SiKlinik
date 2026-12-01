-- ============================================================
-- SiKlinik - TRANSAKSI / STORED PROCEDURE PROSES KRITIS (PostgreSQL 14+)
-- Jalankan SETELAH siklinik_skema_fisik.sql. Aman dijalankan ulang.
--
-- Setiap fungsi sp_* adalah SATU TRANSAKSI ATOMIK: bila ada langkah yang
-- gagal, seluruh perubahan dibatalkan (tidak ada data setengah jadi).
-- Programmer cukup memanggil, mis.:
--     SELECT * FROM sp_daftar_kunjungan(1, 3, 1, 5, 'onsite', 'umum');
-- Fungsi dapat dipanggil di dalam transaksi aplikasi (BEGIN ... COMMIT)
-- bila beberapa langkah ingin digabung; kegagalannya tetap membatalkan
-- transaksi pemanggil.
--
-- Aturan umum:
--   * Parameter pertama selalu p_id_klinik (dari token pengguna), dan
--     semua data yang disentuh diperiksa milik klinik itu (multi-tenant).
--   * p_id_akun = akun pelaku (dari token). Peran akun diperiksa, dan
--     setiap aksi dicatat ke audit_log. p_ip = alamat IP klien.
--   * Baris yang dikunci (FOR UPDATE) mencegah dua pengguna mengubah
--     data yang sama bersamaan (no_antrian ganda, stok minus, bayar ganda).
--
-- Kode kesalahan (SQLSTATE) khusus untuk dipetakan oleh aplikasi:
--   SK001 data tidak ditemukan / bukan milik klinik
--   SK002 status atau isian tidak valid untuk proses ini
--   SK003 stok obat tidak cukup
--   SK004 kuota / jadwal praktik tidak tersedia
--   SK005 jumlah pembayaran melebihi sisa tagihan
--   SK006 akun tidak berwenang (peran, klinik, atau status akun)
-- ============================================================
BEGIN;

-- ------------------------------------------------------------
-- Pembantu
-- ------------------------------------------------------------

-- Memastikan akun aktif, milik klinik tersebut, dan berperan sesuai.
CREATE OR REPLACE FUNCTION fn_cek_akun(p_id_klinik bigint, p_id_akun bigint, p_peran text[])
RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_peran text; v_status text; v_klinik bigint;
BEGIN
  SELECT peran, status_akun, id_klinik INTO v_peran, v_status, v_klinik
  FROM akun_pengguna WHERE id_akun = p_id_akun;
  IF NOT FOUND OR v_klinik IS DISTINCT FROM p_id_klinik THEN
    RAISE EXCEPTION 'Akun % bukan akun klinik %', p_id_akun, p_id_klinik USING ERRCODE = 'SK006';
  END IF;
  IF v_status <> 'aktif' THEN
    RAISE EXCEPTION 'Akun % berstatus %', p_id_akun, v_status USING ERRCODE = 'SK006';
  END IF;
  IF NOT (v_peran = ANY (p_peran)) THEN
    RAISE EXCEPTION 'Peran % tidak berwenang untuk proses ini', v_peran USING ERRCODE = 'SK006';
  END IF;
END $$;

-- Mencatat jejak ke audit_log.
CREATE OR REPLACE FUNCTION fn_audit(p_id_klinik bigint, p_id_akun bigint, p_aksi text,
                                    p_entitas text, p_id_entitas bigint, p_ip text)
RETURNS void LANGUAGE sql AS $$
  INSERT INTO audit_log (id_klinik, id_akun, aksi, entitas, id_entitas, alamat_ip)
  VALUES (p_id_klinik, p_id_akun, p_aksi, p_entitas, p_id_entitas, COALESCE(NULLIF(p_ip, ''), '0.0.0.0'));
$$;

-- Memeriksa tenaga medis: aktif, jenis sesuai, dan bila punya akun maka
-- akun itu harus sama dengan pelaku.
CREATE OR REPLACE FUNCTION fn_cek_tenaga(p_id_klinik bigint, p_id_tenaga bigint, p_jenis text[], p_id_akun bigint)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE t tenaga_medis%ROWTYPE;
BEGIN
  SELECT * INTO t FROM tenaga_medis WHERE id_klinik = p_id_klinik AND id_tenaga_medis = p_id_tenaga;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Tenaga medis % tidak ditemukan di klinik %', p_id_tenaga, p_id_klinik USING ERRCODE = 'SK001';
  END IF;
  IF NOT t.status_aktif THEN
    RAISE EXCEPTION 'Tenaga medis % tidak aktif', p_id_tenaga USING ERRCODE = 'SK002';
  END IF;
  IF NOT (t.jenis_tenaga = ANY (p_jenis)) THEN
    RAISE EXCEPTION 'Tenaga medis % berjenis %, tidak sesuai untuk proses ini', p_id_tenaga, t.jenis_tenaga
      USING ERRCODE = 'SK002';
  END IF;
  IF t.id_akun IS NOT NULL AND t.id_akun <> p_id_akun THEN
    RAISE EXCEPTION 'Akun % bukan akun milik tenaga medis %', p_id_akun, p_id_tenaga USING ERRCODE = 'SK006';
  END IF;
END $$;


-- ============================================================
-- 1. UC01 - Pendaftaran kunjungan dengan nomor antrian dan kuota
-- ============================================================
-- Aturan: pasien aktif; dokter/bidan aktif dan berpraktik pada hari itu
-- (jadwal_dokter); kuota hari itu belum penuh; pasien belum terdaftar pada
-- dokter dan hari yang sama; penjamin BPJS wajib punya no_bpjs.
-- no_antrian = nomor berikutnya per (klinik, dokter, hari), aman dari
-- pendaftaran serentak karena baris tenaga_medis dikunci.
CREATE OR REPLACE FUNCTION sp_daftar_kunjungan(
  p_id_klinik bigint, p_id_pasien bigint, p_id_tenaga_medis bigint, p_id_akun bigint,
  p_jenis_pendaftaran text, p_jenis_penjamin text,
  p_waktu timestamptz DEFAULT now(), p_ip text DEFAULT '0.0.0.0')
RETURNS TABLE (o_id_kunjungan bigint, o_no_antrian int)
LANGUAGE plpgsql AS $$
DECLARE
  v_tgl date := (p_waktu AT TIME ZONE 'Asia/Jakarta')::date;
  v_hari text := (ARRAY['minggu','senin','selasa','rabu','kamis','jumat','sabtu'])
                   [EXTRACT(DOW FROM (p_waktu AT TIME ZONE 'Asia/Jakarta'))::int + 1];
  v_pasien pasien%ROWTYPE;
  v_kuota int; v_terisi int; v_antrian int; v_id bigint;
BEGIN
  PERFORM fn_cek_akun(p_id_klinik, p_id_akun, ARRAY['petugas pendaftaran','admin klinik']);

  SELECT * INTO v_pasien FROM pasien WHERE id_klinik = p_id_klinik AND id_pasien = p_id_pasien;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Pasien % tidak ditemukan di klinik %', p_id_pasien, p_id_klinik USING ERRCODE = 'SK001';
  END IF;
  IF NOT v_pasien.status_aktif THEN
    RAISE EXCEPTION 'Pasien % tidak aktif', p_id_pasien USING ERRCODE = 'SK002';
  END IF;
  IF v_pasien.tgl_registrasi > v_tgl THEN
    RAISE EXCEPTION 'Tanggal kunjungan % lebih awal dari tanggal registrasi pasien %', v_tgl, v_pasien.tgl_registrasi
      USING ERRCODE = 'SK002';
  END IF;
  IF p_jenis_penjamin = 'BPJS' AND v_pasien.no_bpjs IS NULL THEN
    RAISE EXCEPTION 'Pasien % tidak memiliki nomor BPJS', p_id_pasien USING ERRCODE = 'SK002';
  END IF;

  -- Kunci baris tenaga medis: pendaftaran serentak untuk dokter yang sama diantrekan.
  PERFORM 1 FROM tenaga_medis WHERE id_klinik = p_id_klinik AND id_tenaga_medis = p_id_tenaga_medis FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Tenaga medis % tidak ditemukan di klinik %', p_id_tenaga_medis, p_id_klinik USING ERRCODE = 'SK001';
  END IF;
  -- Dokter/bidan yang memiliki akun tidak harus sama dengan pendaftar, jadi akun tidak dicocokkan.
  IF NOT EXISTS (SELECT 1 FROM tenaga_medis WHERE id_klinik = p_id_klinik AND id_tenaga_medis = p_id_tenaga_medis
                 AND status_aktif AND jenis_tenaga IN ('dokter','bidan')) THEN
    RAISE EXCEPTION 'Tenaga medis % tidak aktif atau bukan dokter/bidan', p_id_tenaga_medis USING ERRCODE = 'SK002';
  END IF;

  SELECT COALESCE(SUM(kuota), 0) INTO v_kuota FROM jadwal_dokter
  WHERE id_klinik = p_id_klinik AND id_tenaga_medis = p_id_tenaga_medis AND hari = v_hari;
  IF v_kuota = 0 THEN
    RAISE EXCEPTION 'Tenaga medis % tidak berpraktik pada hari %', p_id_tenaga_medis, v_hari USING ERRCODE = 'SK004';
  END IF;

  SELECT COUNT(*) FILTER (WHERE status_kunjungan <> 'batal'),
         COALESCE(MAX(no_antrian), 0)
    INTO v_terisi, v_antrian
  FROM kunjungan
  WHERE id_klinik = p_id_klinik AND id_tenaga_medis = p_id_tenaga_medis
    AND (tgl_kunjungan AT TIME ZONE 'Asia/Jakarta')::date = v_tgl;
  IF v_terisi >= v_kuota THEN
    RAISE EXCEPTION 'Kuota % penuh untuk % (%)', v_kuota, v_hari, v_tgl USING ERRCODE = 'SK004';
  END IF;

  IF EXISTS (SELECT 1 FROM kunjungan
             WHERE id_klinik = p_id_klinik AND id_pasien = p_id_pasien AND id_tenaga_medis = p_id_tenaga_medis
               AND status_kunjungan <> 'batal'
               AND (tgl_kunjungan AT TIME ZONE 'Asia/Jakarta')::date = v_tgl) THEN
    RAISE EXCEPTION 'Pasien % sudah terdaftar pada tenaga medis % tanggal %', p_id_pasien, p_id_tenaga_medis, v_tgl
      USING ERRCODE = 'SK002';
  END IF;

  INSERT INTO kunjungan (id_klinik, id_pasien, id_tenaga_medis, id_akun, tgl_kunjungan, no_antrian,
                         jenis_pendaftaran, jenis_penjamin)
  VALUES (p_id_klinik, p_id_pasien, p_id_tenaga_medis, p_id_akun, p_waktu, v_antrian + 1,
          p_jenis_pendaftaran, p_jenis_penjamin)
  RETURNING id_kunjungan INTO v_id;

  PERFORM fn_audit(p_id_klinik, p_id_akun, 'tambah', 'kunjungan', v_id, p_ip);
  o_id_kunjungan := v_id; o_no_antrian := v_antrian + 1;
  RETURN NEXT;
END $$;


-- ============================================================
-- 2. UC03 - Pemeriksaan: mulai, selesaikan (rekam medis), ubah
-- ============================================================
CREATE OR REPLACE FUNCTION sp_mulai_pemeriksaan(
  p_id_klinik bigint, p_id_kunjungan bigint, p_id_akun bigint, p_ip text DEFAULT '0.0.0.0')
RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_status text;
BEGIN
  PERFORM fn_cek_akun(p_id_klinik, p_id_akun, ARRAY['dokter','perawat/bidan']);
  SELECT status_kunjungan INTO v_status FROM kunjungan
  WHERE id_klinik = p_id_klinik AND id_kunjungan = p_id_kunjungan FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Kunjungan % tidak ditemukan', p_id_kunjungan USING ERRCODE = 'SK001';
  END IF;
  IF v_status <> 'menunggu' THEN
    RAISE EXCEPTION 'Kunjungan % berstatus %, bukan menunggu', p_id_kunjungan, v_status USING ERRCODE = 'SK002';
  END IF;
  UPDATE kunjungan SET status_kunjungan = 'diperiksa' WHERE id_klinik = p_id_klinik AND id_kunjungan = p_id_kunjungan;
  PERFORM fn_audit(p_id_klinik, p_id_akun, 'ubah', 'kunjungan', p_id_kunjungan, p_ip);
END $$;

-- Membuat rekam medis dan menandai kunjungan selesai dalam satu transaksi,
-- sehingga tidak ada "kunjungan selesai tanpa rekam medis".
CREATE OR REPLACE FUNCTION sp_selesaikan_pemeriksaan(
  p_id_klinik bigint, p_id_kunjungan bigint, p_id_tenaga_medis bigint, p_id_akun bigint,
  p_keluhan text, p_tanda_vital text, p_diagnosis text, p_tindakan text, p_catatan text,
  p_ip text DEFAULT '0.0.0.0')
RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE v_status text; v_id bigint;
BEGIN
  PERFORM fn_cek_akun(p_id_klinik, p_id_akun, ARRAY['dokter','perawat/bidan']);
  PERFORM fn_cek_tenaga(p_id_klinik, p_id_tenaga_medis, ARRAY['dokter','bidan'], p_id_akun);

  SELECT status_kunjungan INTO v_status FROM kunjungan
  WHERE id_klinik = p_id_klinik AND id_kunjungan = p_id_kunjungan FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Kunjungan % tidak ditemukan', p_id_kunjungan USING ERRCODE = 'SK001';
  END IF;
  IF v_status NOT IN ('menunggu','diperiksa') THEN
    RAISE EXCEPTION 'Kunjungan % berstatus %', p_id_kunjungan, v_status USING ERRCODE = 'SK002';
  END IF;
  IF btrim(COALESCE(p_keluhan, '')) = '' OR btrim(COALESCE(p_diagnosis, '')) = '' THEN
    RAISE EXCEPTION 'Keluhan dan diagnosis wajib diisi' USING ERRCODE = 'SK002';
  END IF;

  INSERT INTO rekam_medis (id_klinik, id_kunjungan, id_tenaga_medis, keluhan, tanda_vital, diagnosis, tindakan, catatan)
  VALUES (p_id_klinik, p_id_kunjungan, p_id_tenaga_medis, p_keluhan, p_tanda_vital, p_diagnosis, p_tindakan, p_catatan)
  RETURNING id_rekam_medis INTO v_id;

  UPDATE kunjungan SET status_kunjungan = 'selesai' WHERE id_klinik = p_id_klinik AND id_kunjungan = p_id_kunjungan;

  PERFORM fn_audit(p_id_klinik, p_id_akun, 'tambah', 'rekam_medis', v_id, p_ip);
  RETURN v_id;
END $$;

CREATE OR REPLACE FUNCTION sp_ubah_rekam_medis(
  p_id_klinik bigint, p_id_rekam_medis bigint, p_id_akun bigint,
  p_keluhan text, p_tanda_vital text, p_diagnosis text, p_tindakan text, p_catatan text,
  p_ip text DEFAULT '0.0.0.0')
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM fn_cek_akun(p_id_klinik, p_id_akun, ARRAY['dokter','perawat/bidan']);
  IF btrim(COALESCE(p_keluhan, '')) = '' OR btrim(COALESCE(p_diagnosis, '')) = '' THEN
    RAISE EXCEPTION 'Keluhan dan diagnosis wajib diisi' USING ERRCODE = 'SK002';
  END IF;
  UPDATE rekam_medis
     SET keluhan = p_keluhan, tanda_vital = p_tanda_vital, diagnosis = p_diagnosis,
         tindakan = p_tindakan, catatan = p_catatan, tgl_diubah = clock_timestamp()
   WHERE id_klinik = p_id_klinik AND id_rekam_medis = p_id_rekam_medis;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Rekam medis % tidak ditemukan', p_id_rekam_medis USING ERRCODE = 'SK001';
  END IF;
  PERFORM fn_audit(p_id_klinik, p_id_akun, 'ubah', 'rekam_medis', p_id_rekam_medis, p_ip);
END $$;


-- ============================================================
-- 3. UC04 - Peresepan: resep dan seluruh baris obatnya sekaligus
-- ============================================================
-- p_items: JSON array, contoh:
--   '[{"id_obat":1,"jumlah":10,"dosis":"500 mg","aturan_pakai":"3x1 sesudah makan"}]'
CREATE OR REPLACE FUNCTION sp_buat_resep(
  p_id_klinik bigint, p_id_rekam_medis bigint, p_id_tenaga_medis bigint, p_id_akun bigint,
  p_items jsonb, p_ip text DEFAULT '0.0.0.0')
RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE v_id bigint; v_n int; v_distinct int; v_valid int;
BEGIN
  PERFORM fn_cek_akun(p_id_klinik, p_id_akun, ARRAY['dokter']);
  PERFORM fn_cek_tenaga(p_id_klinik, p_id_tenaga_medis, ARRAY['dokter'], p_id_akun);

  PERFORM 1 FROM rekam_medis WHERE id_klinik = p_id_klinik AND id_rekam_medis = p_id_rekam_medis;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Rekam medis % tidak ditemukan', p_id_rekam_medis USING ERRCODE = 'SK001';
  END IF;

  IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array' OR jsonb_array_length(p_items) = 0 THEN
    RAISE EXCEPTION 'Resep harus memuat minimal satu obat (JSON array)' USING ERRCODE = 'SK002';
  END IF;

  SELECT COUNT(*), COUNT(DISTINCT (e->>'id_obat')::bigint) INTO v_n, v_distinct
  FROM jsonb_array_elements(p_items) e;
  IF v_n <> v_distinct THEN
    RAISE EXCEPTION 'Obat yang sama muncul lebih dari sekali pada resep' USING ERRCODE = 'SK002';
  END IF;

  SELECT COUNT(*) INTO v_valid
  FROM jsonb_array_elements(p_items) e
  JOIN obat o ON o.id_klinik = p_id_klinik AND o.id_obat = (e->>'id_obat')::bigint AND o.status_aktif
  WHERE COALESCE((e->>'jumlah')::int, 0) > 0
    AND btrim(COALESCE(e->>'dosis', '')) <> '' AND btrim(COALESCE(e->>'aturan_pakai', '')) <> '';
  IF v_valid <> v_n THEN
    RAISE EXCEPTION 'Ada obat yang tidak aktif/bukan milik klinik, atau jumlah/dosis/aturan_pakai kosong'
      USING ERRCODE = 'SK002';
  END IF;

  INSERT INTO resep (id_klinik, id_rekam_medis, id_tenaga_medis)
  VALUES (p_id_klinik, p_id_rekam_medis, p_id_tenaga_medis) RETURNING id_resep INTO v_id;

  INSERT INTO detail_resep (id_klinik, id_resep, id_obat, jumlah, dosis, aturan_pakai)
  SELECT p_id_klinik, v_id, (e->>'id_obat')::bigint, (e->>'jumlah')::int, e->>'dosis', e->>'aturan_pakai'
  FROM jsonb_array_elements(p_items) e;

  PERFORM fn_audit(p_id_klinik, p_id_akun, 'tambah', 'resep', v_id, p_ip);
  RETURN v_id;
END $$;


-- ============================================================
-- 4. UC05 - Penyerahan obat: kurangi stok per batch (FEFO), catat jejak
-- ============================================================
-- First-Expired-First-Out: batch dengan kedaluwarsa terdekat dipakai lebih
-- dulu; batch kedaluwarsa atau belum masuk tidak dipakai. Satu baris resep
-- dapat dipenuhi dari beberapa batch. Bila stok satu obat saja kurang,
-- SELURUH penyerahan dibatalkan (SK003). Hasil: satu baris per batch yang dipakai.
CREATE OR REPLACE FUNCTION sp_serahkan_obat(
  p_id_klinik bigint, p_id_resep bigint, p_id_akun bigint, p_ip text DEFAULT '0.0.0.0')
RETURNS TABLE (o_id_penyerahan bigint, o_id_detail_resep bigint, o_id_stok bigint, o_no_batch text, o_jumlah int)
LANGUAGE plpgsql AS $$
DECLARE
  v_status text; v_hari date := (now() AT TIME ZONE 'Asia/Jakarta')::date;
  d record; b record; v_sisa int; v_ambil int; v_id bigint; v_ada boolean := false;
BEGIN
  PERFORM fn_cek_akun(p_id_klinik, p_id_akun, ARRAY['apoteker']);

  SELECT status_resep INTO v_status FROM resep
  WHERE id_klinik = p_id_klinik AND id_resep = p_id_resep FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Resep % tidak ditemukan', p_id_resep USING ERRCODE = 'SK001';
  END IF;
  IF v_status <> 'menunggu' THEN
    RAISE EXCEPTION 'Resep % berstatus %, tidak dapat diserahkan', p_id_resep, v_status USING ERRCODE = 'SK002';
  END IF;

  -- Urut menurut id_obat: urutan penguncian batch seragam antar-transaksi (mencegah deadlock).
  FOR d IN SELECT dr.id_detail_resep, dr.id_obat, dr.jumlah, o.nama_obat
           FROM detail_resep dr JOIN obat o ON o.id_klinik = dr.id_klinik AND o.id_obat = dr.id_obat
           WHERE dr.id_klinik = p_id_klinik AND dr.id_resep = p_id_resep
           ORDER BY dr.id_obat
  LOOP
    v_ada := true;
    v_sisa := d.jumlah;
    FOR b IN SELECT id_stok, no_batch, jumlah FROM stok_obat
             WHERE id_klinik = p_id_klinik AND id_obat = d.id_obat AND jumlah > 0
               AND tgl_kedaluwarsa >= v_hari AND tgl_masuk <= v_hari
             ORDER BY tgl_kedaluwarsa, id_stok
             FOR UPDATE
    LOOP
      EXIT WHEN v_sisa = 0;
      v_ambil := LEAST(v_sisa, b.jumlah);
      UPDATE stok_obat SET jumlah = jumlah - v_ambil WHERE id_klinik = p_id_klinik AND id_stok = b.id_stok;
      INSERT INTO penyerahan_obat (id_klinik, id_detail_resep, id_stok, id_akun, jumlah)
      VALUES (p_id_klinik, d.id_detail_resep, b.id_stok, p_id_akun, v_ambil)
      RETURNING id_penyerahan INTO v_id;
      v_sisa := v_sisa - v_ambil;
      o_id_penyerahan := v_id; o_id_detail_resep := d.id_detail_resep;
      o_id_stok := b.id_stok; o_no_batch := b.no_batch; o_jumlah := v_ambil;
      RETURN NEXT;
    END LOOP;
    IF v_sisa > 0 THEN
      RAISE EXCEPTION 'Stok % tidak cukup: kurang % dari % yang diminta', d.nama_obat, v_sisa, d.jumlah
        USING ERRCODE = 'SK003';
    END IF;
  END LOOP;

  IF NOT v_ada THEN
    RAISE EXCEPTION 'Resep % tidak memiliki baris obat', p_id_resep USING ERRCODE = 'SK002';
  END IF;

  UPDATE resep SET status_resep = 'diserahkan' WHERE id_klinik = p_id_klinik AND id_resep = p_id_resep;
  PERFORM fn_audit(p_id_klinik, p_id_akun, 'ubah', 'resep', p_id_resep, p_ip);
END $$;

-- Penerimaan stok baru (satu batch).
CREATE OR REPLACE FUNCTION sp_tambah_stok(
  p_id_klinik bigint, p_id_obat bigint, p_id_akun bigint,
  p_no_batch text, p_jumlah int, p_tgl_kedaluwarsa date, p_ip text DEFAULT '0.0.0.0')
RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE v_id bigint; v_hari date := (now() AT TIME ZONE 'Asia/Jakarta')::date;
BEGIN
  PERFORM fn_cek_akun(p_id_klinik, p_id_akun, ARRAY['apoteker','manajer operasional']);
  PERFORM 1 FROM obat WHERE id_klinik = p_id_klinik AND id_obat = p_id_obat AND status_aktif;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Obat % tidak ditemukan/aktif di klinik %', p_id_obat, p_id_klinik USING ERRCODE = 'SK001';
  END IF;
  IF p_jumlah IS NULL OR p_jumlah <= 0 OR btrim(COALESCE(p_no_batch, '')) = '' THEN
    RAISE EXCEPTION 'Jumlah harus > 0 dan nomor batch wajib diisi' USING ERRCODE = 'SK002';
  END IF;
  IF p_tgl_kedaluwarsa < v_hari THEN
    RAISE EXCEPTION 'Batch % sudah kedaluwarsa (%)', p_no_batch, p_tgl_kedaluwarsa USING ERRCODE = 'SK002';
  END IF;
  -- Batch yang sama untuk obat yang sama ditambahkan ke baris yang ada (tidak membuat baris ganda).
  UPDATE stok_obat SET jumlah = jumlah + p_jumlah
   WHERE id_klinik = p_id_klinik AND id_obat = p_id_obat AND no_batch = p_no_batch
     AND tgl_kedaluwarsa = p_tgl_kedaluwarsa
  RETURNING id_stok INTO v_id;
  IF v_id IS NULL THEN
    INSERT INTO stok_obat (id_klinik, id_obat, no_batch, jumlah, tgl_masuk, tgl_kedaluwarsa)
    VALUES (p_id_klinik, p_id_obat, p_no_batch, p_jumlah, v_hari, p_tgl_kedaluwarsa)
    RETURNING id_stok INTO v_id;
    PERFORM fn_audit(p_id_klinik, p_id_akun, 'tambah', 'stok_obat', v_id, p_ip);
  ELSE
    PERFORM fn_audit(p_id_klinik, p_id_akun, 'ubah', 'stok_obat', v_id, p_ip);
  END IF;
  RETURN v_id;
END $$;


-- ============================================================
-- 5. UC07 - Penagihan: tagihan + semua barisnya + total dalam satu transaksi
-- ============================================================
-- Baris layanan diambil dari p_layanan, contoh '[{"id_layanan":1,"qty":1}]'.
-- Baris obat otomatis diambil dari semua resep (tidak batal) pada rekam medis
-- kunjungan itu. Harga disalin dari master saat ini (fakta saat transaksi,
-- tidak berubah meski master berubah). total = jumlah seluruh subtotal.
CREATE OR REPLACE FUNCTION sp_buat_tagihan(
  p_id_klinik bigint, p_id_kunjungan bigint, p_id_akun bigint,
  p_layanan jsonb DEFAULT '[]'::jsonb, p_ip text DEFAULT '0.0.0.0')
RETURNS bigint LANGUAGE plpgsql AS $$
DECLARE v_status text; v_id bigint; v_total numeric(14,2); v_n int; v_valid int;
BEGIN
  PERFORM fn_cek_akun(p_id_klinik, p_id_akun, ARRAY['kasir','keuangan/pimpinan','admin klinik']);

  SELECT status_kunjungan INTO v_status FROM kunjungan
  WHERE id_klinik = p_id_klinik AND id_kunjungan = p_id_kunjungan FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Kunjungan % tidak ditemukan', p_id_kunjungan USING ERRCODE = 'SK001';
  END IF;
  IF v_status = 'batal' THEN
    RAISE EXCEPTION 'Kunjungan % dibatalkan, tidak dapat ditagih', p_id_kunjungan USING ERRCODE = 'SK002';
  END IF;
  IF EXISTS (SELECT 1 FROM tagihan WHERE id_klinik = p_id_klinik AND id_kunjungan = p_id_kunjungan) THEN
    RAISE EXCEPTION 'Kunjungan % sudah memiliki tagihan', p_id_kunjungan USING ERRCODE = 'SK002';
  END IF;

  IF p_layanan IS NULL OR jsonb_typeof(p_layanan) <> 'array' THEN
    RAISE EXCEPTION 'p_layanan harus berupa JSON array' USING ERRCODE = 'SK002';
  END IF;
  SELECT COUNT(*) INTO v_n FROM jsonb_array_elements(p_layanan);
  SELECT COUNT(*) INTO v_valid
  FROM jsonb_array_elements(p_layanan) e
  JOIN layanan l ON l.id_klinik = p_id_klinik AND l.id_layanan = (e->>'id_layanan')::bigint AND l.status_aktif
  WHERE COALESCE((e->>'qty')::int, 0) > 0;
  IF v_valid <> v_n THEN
    RAISE EXCEPTION 'Ada layanan yang tidak aktif/bukan milik klinik, atau qty tidak valid' USING ERRCODE = 'SK002';
  END IF;

  INSERT INTO tagihan (id_klinik, id_kunjungan) VALUES (p_id_klinik, p_id_kunjungan)
  RETURNING id_tagihan INTO v_id;

  -- Baris layanan (layanan yang sama digabung, qty dijumlahkan)
  INSERT INTO detail_tagihan (id_klinik, id_tagihan, id_layanan, deskripsi, qty, harga_satuan, subtotal)
  SELECT p_id_klinik, v_id, l.id_layanan, l.nama_layanan, SUM((e->>'qty')::int), l.tarif,
         SUM((e->>'qty')::int) * l.tarif
  FROM jsonb_array_elements(p_layanan) e
  JOIN layanan l ON l.id_klinik = p_id_klinik AND l.id_layanan = (e->>'id_layanan')::bigint
  GROUP BY l.id_layanan, l.nama_layanan, l.tarif;

  -- Baris obat dari resep kunjungan ini
  INSERT INTO detail_tagihan (id_klinik, id_tagihan, id_detail_resep, deskripsi, qty, harga_satuan, subtotal)
  SELECT p_id_klinik, v_id, dr.id_detail_resep, o.nama_obat, dr.jumlah, o.harga_jual, dr.jumlah * o.harga_jual
  FROM rekam_medis rm
  JOIN resep s ON s.id_klinik = rm.id_klinik AND s.id_rekam_medis = rm.id_rekam_medis AND s.status_resep <> 'batal'
  JOIN detail_resep dr ON dr.id_klinik = s.id_klinik AND dr.id_resep = s.id_resep
  JOIN obat o ON o.id_klinik = dr.id_klinik AND o.id_obat = dr.id_obat
  WHERE rm.id_klinik = p_id_klinik AND rm.id_kunjungan = p_id_kunjungan;

  SELECT COALESCE(SUM(subtotal), 0) INTO v_total FROM detail_tagihan
  WHERE id_klinik = p_id_klinik AND id_tagihan = v_id;
  IF v_total = 0 THEN
    RAISE EXCEPTION 'Tagihan kosong: tidak ada layanan maupun obat untuk kunjungan %', p_id_kunjungan
      USING ERRCODE = 'SK002';
  END IF;

  UPDATE tagihan SET total = v_total WHERE id_klinik = p_id_klinik AND id_tagihan = v_id;
  PERFORM fn_audit(p_id_klinik, p_id_akun, 'tambah', 'tagihan', v_id, p_ip);
  RETURN v_id;
END $$;

-- Mencatat pembayaran (boleh dicicil). Tagihan otomatis 'lunas' saat total terpenuhi.
CREATE OR REPLACE FUNCTION sp_catat_pembayaran(
  p_id_klinik bigint, p_id_tagihan bigint, p_id_akun bigint,
  p_jumlah numeric, p_metode text, p_ip text DEFAULT '0.0.0.0')
RETURNS TABLE (o_id_pembayaran bigint, o_total numeric, o_terbayar numeric, o_sisa numeric, o_status_tagihan text)
LANGUAGE plpgsql AS $$
DECLARE v_total numeric(14,2); v_status text; v_lama numeric(14,2); v_baru numeric(14,2); v_id bigint; v_st text;
BEGIN
  PERFORM fn_cek_akun(p_id_klinik, p_id_akun, ARRAY['kasir','keuangan/pimpinan']);
  IF p_jumlah IS NULL OR p_jumlah <= 0 THEN
    RAISE EXCEPTION 'Jumlah bayar harus > 0' USING ERRCODE = 'SK002';
  END IF;

  SELECT total, status_tagihan INTO v_total, v_status FROM tagihan
  WHERE id_klinik = p_id_klinik AND id_tagihan = p_id_tagihan FOR UPDATE;   -- bayar serentak diantrekan
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Tagihan % tidak ditemukan', p_id_tagihan USING ERRCODE = 'SK001';
  END IF;
  IF v_status <> 'belum lunas' THEN
    RAISE EXCEPTION 'Tagihan % berstatus %', p_id_tagihan, v_status USING ERRCODE = 'SK002';
  END IF;

  SELECT COALESCE(SUM(jumlah_bayar), 0) INTO v_lama FROM pembayaran
  WHERE id_klinik = p_id_klinik AND id_tagihan = p_id_tagihan;
  IF v_lama + p_jumlah > v_total THEN
    RAISE EXCEPTION 'Pembayaran % melebihi sisa tagihan %', p_jumlah, v_total - v_lama USING ERRCODE = 'SK005';
  END IF;

  INSERT INTO pembayaran (id_klinik, id_tagihan, id_akun, jumlah_bayar, metode_bayar)
  VALUES (p_id_klinik, p_id_tagihan, p_id_akun, p_jumlah, p_metode) RETURNING id_pembayaran INTO v_id;

  v_baru := v_lama + p_jumlah;
  v_st := 'belum lunas';
  IF v_baru = v_total THEN
    UPDATE tagihan SET status_tagihan = 'lunas' WHERE id_klinik = p_id_klinik AND id_tagihan = p_id_tagihan;
    v_st := 'lunas';
  END IF;

  PERFORM fn_audit(p_id_klinik, p_id_akun, 'tambah', 'pembayaran', v_id, p_ip);
  o_id_pembayaran := v_id; o_total := v_total; o_terbayar := v_baru; o_sisa := v_total - v_baru;
  o_status_tagihan := v_st;
  RETURN NEXT;
END $$;


-- ============================================================
-- 6. Pembatalan kunjungan (menyeluruh)
-- ============================================================
-- Hanya bila belum ada rekam medis dan belum ada pembayaran. Tagihan yang
-- sudah ada ikut dibatalkan. Kunjungan yang sudah diperiksa/selesai tidak
-- dapat dibatalkan (rekam medis tidak boleh hilang).
CREATE OR REPLACE FUNCTION sp_batalkan_kunjungan(
  p_id_klinik bigint, p_id_kunjungan bigint, p_id_akun bigint, p_ip text DEFAULT '0.0.0.0')
RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_status text;
BEGIN
  PERFORM fn_cek_akun(p_id_klinik, p_id_akun, ARRAY['petugas pendaftaran','admin klinik']);
  SELECT status_kunjungan INTO v_status FROM kunjungan
  WHERE id_klinik = p_id_klinik AND id_kunjungan = p_id_kunjungan FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Kunjungan % tidak ditemukan', p_id_kunjungan USING ERRCODE = 'SK001';
  END IF;
  IF v_status = 'batal' THEN
    RAISE EXCEPTION 'Kunjungan % sudah dibatalkan', p_id_kunjungan USING ERRCODE = 'SK002';
  END IF;
  IF EXISTS (SELECT 1 FROM rekam_medis WHERE id_klinik = p_id_klinik AND id_kunjungan = p_id_kunjungan) THEN
    RAISE EXCEPTION 'Kunjungan % sudah memiliki rekam medis, tidak dapat dibatalkan', p_id_kunjungan
      USING ERRCODE = 'SK002';
  END IF;
  IF EXISTS (SELECT 1 FROM pembayaran p JOIN tagihan t ON t.id_klinik = p.id_klinik AND t.id_tagihan = p.id_tagihan
             WHERE t.id_klinik = p_id_klinik AND t.id_kunjungan = p_id_kunjungan) THEN
    RAISE EXCEPTION 'Kunjungan % sudah ada pembayaran, tidak dapat dibatalkan', p_id_kunjungan
      USING ERRCODE = 'SK002';
  END IF;

  UPDATE tagihan SET status_tagihan = 'batal'
   WHERE id_klinik = p_id_klinik AND id_kunjungan = p_id_kunjungan AND status_tagihan <> 'batal';
  UPDATE kunjungan SET status_kunjungan = 'batal' WHERE id_klinik = p_id_klinik AND id_kunjungan = p_id_kunjungan;
  PERFORM fn_audit(p_id_klinik, p_id_akun, 'ubah', 'kunjungan', p_id_kunjungan, p_ip);
END $$;


-- ============================================================
-- 7. UC16 - Langganan SaaS (dijalankan tim platform / penjadwal bulanan)
-- ============================================================
-- Menerbitkan tagihan satu periode (format 'YYYY-MM') untuk semua klinik
-- berstatus aktif yang sudah bergabung pada atau sebelum periode itu.
-- Jumlah disalin dari harga paket saat ini. Aman dijalankan ulang: klinik
-- yang sudah punya tagihan periode itu dilewati. Mengembalikan jumlah tagihan baru.
CREATE OR REPLACE FUNCTION sp_terbitkan_tagihan_langganan(p_periode text, p_hari_jatuh_tempo int DEFAULT 10)
RETURNS int LANGUAGE plpgsql AS $$
DECLARE v_n int;
BEGIN
  IF p_periode !~ '^[0-9]{4}-(0[1-9]|1[0-2])$' THEN
    RAISE EXCEPTION 'Periode harus berformat YYYY-MM, bukan %', p_periode USING ERRCODE = 'SK002';
  END IF;
  IF p_hari_jatuh_tempo NOT BETWEEN 1 AND 28 THEN
    RAISE EXCEPTION 'Hari jatuh tempo harus 1 sampai 28' USING ERRCODE = 'SK002';
  END IF;
  INSERT INTO tagihan_langganan (id_klinik, periode, jumlah, tgl_jatuh_tempo)
  SELECT k.id_klinik, p_periode, pk.harga_bulanan,
         to_date(p_periode || '-01', 'YYYY-MM-DD') + (p_hari_jatuh_tempo - 1)
  FROM klinik k JOIN paket_langganan pk ON pk.id_paket = k.id_paket
  WHERE k.status_langganan = 'aktif' AND to_char(k.tgl_bergabung, 'YYYY-MM') <= p_periode
  ON CONFLICT (id_klinik, periode) DO NOTHING;
  GET DIAGNOSTICS v_n = ROW_COUNT;
  RETURN v_n;
END $$;

-- Menandai tagihan langganan yang lewat jatuh tempo sebagai 'terlambat'.
CREATE OR REPLACE FUNCTION sp_tandai_langganan_terlambat(
  p_tanggal date DEFAULT (now() AT TIME ZONE 'Asia/Jakarta')::date)
RETURNS int LANGUAGE plpgsql AS $$
DECLARE v_n int;
BEGIN
  UPDATE tagihan_langganan SET status_bayar = 'terlambat'
   WHERE status_bayar = 'belum dibayar' AND tgl_jatuh_tempo < p_tanggal;
  GET DIAGNOSTICS v_n = ROW_COUNT;
  RETURN v_n;
END $$;

-- Mencatat pembayaran langganan dari payment gateway (callback/konfirmasi).
CREATE OR REPLACE FUNCTION sp_bayar_tagihan_langganan(
  p_id_tagihan_langganan bigint, p_ref_payment_gateway text, p_waktu timestamptz DEFAULT now())
RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_status text;
BEGIN
  IF btrim(COALESCE(p_ref_payment_gateway, '')) = '' THEN
    RAISE EXCEPTION 'Referensi payment gateway wajib diisi' USING ERRCODE = 'SK002';
  END IF;
  SELECT status_bayar INTO v_status FROM tagihan_langganan
  WHERE id_tagihan_langganan = p_id_tagihan_langganan FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Tagihan langganan % tidak ditemukan', p_id_tagihan_langganan USING ERRCODE = 'SK001';
  END IF;
  IF v_status = 'dibayar' THEN
    RAISE EXCEPTION 'Tagihan langganan % sudah dibayar', p_id_tagihan_langganan USING ERRCODE = 'SK002';
  END IF;
  UPDATE tagihan_langganan
     SET status_bayar = 'dibayar', tgl_bayar = p_waktu, ref_payment_gateway = p_ref_payment_gateway
   WHERE id_tagihan_langganan = p_id_tagihan_langganan;
END $$;

COMMIT;
