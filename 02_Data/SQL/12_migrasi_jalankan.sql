-- =====================================================================
-- SiKlinik · 12_migrasi_jalankan.sql
-- Membersihkan, memvalidasi, lalu memuat migrasi.stg_register_lama ke tabel inti:
-- pasien, kunjungan, rekam_medis, tagihan, detail_tagihan, pembayaran.
--
-- Pakai (setelah 10_migrasi_setup.sql dan staging terisi, lihat README):
--   psql -d siklinik -v ON_ERROR_STOP=1 -v batch=MIG-2026-01 -v klinik=1 -f 12_migrasi_jalankan.sql
--
-- Sifat     : satu transaksi (gagal di tengah = tidak ada yang masuk) dan satu batch
--             hanya boleh dijalankan sekali (nama batch unik). Baris bermasalah TIDAK
--             menghentikan migrasi: dicatat di migrasi.tolak lengkap dengan alasan,
--             untuk diperbaiki di spreadsheet lalu dimuat sebagai batch baru.
-- Keputusan pemetaan (perlu disetujui pemilik klinik, lihat Rencana Migrasi):
--   * Hanya pasien, kunjungan, rekam medis, tagihan, dan pembayaran yang dimigrasi.
--     Resep, penyerahan obat, dan stok TIDAK dimigrasi (tidak tercatat per obat di buku lama).
--   * no_rm baru dibuat berurutan format RM-nnnnn; no RM lama disimpan di migrasi.jejak.
--   * Pasien yang NIK-nya sudah ada di klinik yang sama dipakai ulang (tidak diduplikasi);
--     tanpa NIK, dikenali dari no_rm_lama yang sudah pernah dimigrasi di klinik itu.
--   * Kunjungan lama berstatus 'selesai' (atau 'batal'); tagihan memakai harga di buku lama
--     (harga historis), bukan tarif layanan sekarang.
--   * Pencatat kunjungan = akun petugas pendaftaran, kasir pembayaran = akun kasir klinik itu.
-- =====================================================================
BEGIN;
SET TIME ZONE 'Asia/Jakarta';
SELECT set_config('migrasi.batch',  :'batch',  true),
       set_config('migrasi.klinik', :'klinik', true);

DO $$
DECLARE b TEXT := current_setting('migrasi.batch'); k TEXT := current_setting('migrasi.klinik');
BEGIN
  IF b !~ '^[A-Za-z0-9-]{3,14}$' THEN
    RAISE EXCEPTION 'Nama batch "%" tidak valid (3-14 karakter huruf/angka/-)', b;
  END IF;
  IF k !~ '^[0-9]{1,9}$' THEN
    RAISE EXCEPTION 'id_klinik "%" tidak valid (harus angka)', k;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM klinik WHERE id_klinik = k::bigint) THEN
    RAISE EXCEPTION 'id_klinik % tidak ditemukan', k;
  END IF;
  IF EXISTS (SELECT 1 FROM migrasi.batch WHERE batch_id = b) THEN
    RAISE EXCEPTION 'Batch % sudah pernah dijalankan; pakai nama batch baru', b;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM migrasi.stg_register_lama) THEN
    RAISE EXCEPTION 'Staging kosong: muat CSV anonim dengan \copy lebih dulu';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM akun_pengguna WHERE id_klinik = k::bigint AND peran = 'petugas pendaftaran' AND status_akun = 'aktif')
     OR NOT EXISTS (SELECT 1 FROM akun_pengguna WHERE id_klinik = k::bigint AND peran = 'kasir' AND status_akun = 'aktif')
     OR NOT EXISTS (SELECT 1 FROM akun_pengguna WHERE id_klinik = k::bigint AND peran = 'admin klinik' AND status_akun = 'aktif') THEN
    RAISE EXCEPTION 'Klinik % wajib punya akun aktif: petugas pendaftaran, kasir, dan admin klinik', k;
  END IF;
END $$;

-- ---------------------------------------------------------------------
-- 1. BERSIHKAN + VALIDASI -> tabel kerja (satu baris per baris sumber)
-- ---------------------------------------------------------------------
CREATE TEMP TABLE _bersih ON COMMIT DROP AS
WITH d AS (
  SELECT row_number() OVER (ORDER BY s.ctid)                    AS urut,
         s::text                                                AS baris_asli,
         btrim(coalesce(s.no_lama,''))                          AS no_lama,
         btrim(coalesce(s.no_rm_lama,''))                       AS rm_lama,
         btrim(coalesce(s.nama,''))                             AS nama,
         regexp_replace(coalesce(s.nik,''), '\s', '', 'g')      AS nik_mentah,
         CASE lower(btrim(coalesce(s.jenis_kelamin,'')))
           WHEN 'l' THEN 'laki-laki' WHEN 'lk' THEN 'laki-laki' WHEN 'laki-laki' THEN 'laki-laki' WHEN 'laki' THEN 'laki-laki' WHEN 'pria' THEN 'laki-laki'
           WHEN 'p' THEN 'perempuan' WHEN 'pr' THEN 'perempuan' WHEN 'perempuan' THEN 'perempuan' WHEN 'wanita' THEN 'perempuan'
         END                                                    AS jk,
         migrasi.parse_tgl(s.tgl_lahir)                         AS tgl_lahir,
         (btrim(coalesce(s.tgl_lahir,'')) <> '' AND migrasi.parse_tgl(s.tgl_lahir) IS NULL) AS tgl_lahir_rusak,
         nullif(btrim(coalesce(s.alamat,'')),'')                AS alamat,
         migrasi.bersih_hp(s.no_telepon)                        AS telp,
         (btrim(coalesce(s.no_telepon,'')) <> '' AND migrasi.bersih_hp(s.no_telepon) IS NULL) AS telp_rusak,
         regexp_replace(coalesce(s.no_bpjs,''), '\D', '', 'g')  AS bpjs_digit,
         (btrim(coalesce(s.no_bpjs,'')) <> '')                  AS bpjs_isi,
         migrasi.parse_tgl(s.tgl_kunjungan)                     AS tgl_kunj,
         btrim(coalesce(s.dokter,''))                           AS dokter_teks,
         dk.id_tenaga_medis,
         btrim(coalesce(s.penjamin,''))                         AS penjamin_teks,
         (SELECT jenis_penjamin FROM migrasi.map_penjamin WHERE alias = lower(btrim(coalesce(s.penjamin,'')))) AS penjamin_map,
         nullif(btrim(coalesce(s.keluhan,'')),'')               AS keluhan,
         nullif(btrim(coalesce(s.diagnosis,'')),'')             AS diagnosis,
         nullif(btrim(coalesce(s.tindakan,'')),'')              AS tindakan,
         btrim(coalesce(s.layanan,''))                          AS layanan_teks,
         ly.id_layanan, ly.nama_layanan, ly.tarif,
         btrim(coalesce(s.qty,''))                              AS qty_teks,
         regexp_replace(coalesce(s.harga_satuan,''), '\D', '', 'g') AS harga_teks,
         lower(btrim(coalesce(s.status_bayar,'')))              AS status_teks,
         migrasi.parse_tgl(s.tgl_bayar)                         AS tgl_bayar,
         regexp_replace(coalesce(s.jumlah_bayar,''), '\D', '', 'g') AS bayar_teks,
         lower(btrim(coalesce(s.metode_bayar,'')))              AS metode_teks,
         (SELECT metode_bayar FROM migrasi.map_metode WHERE alias = lower(btrim(coalesce(s.metode_bayar,'')))) AS metode_map
  FROM migrasi.stg_register_lama s
  CROSS JOIN LATERAL (SELECT coalesce((SELECT nama_layanan FROM migrasi.map_layanan WHERE alias = lower(btrim(coalesce(s.layanan,'')))),
                                      btrim(coalesce(s.layanan,''))) AS nm) a
  LEFT JOIN LATERAL (SELECT l.id_layanan, l.nama_layanan, l.tarif FROM layanan l
                     WHERE l.id_klinik = migrasi.klinik_aktif() AND lower(l.nama_layanan) = lower(a.nm)
                     ORDER BY l.id_layanan LIMIT 1) ly ON true
  CROSS JOIN LATERAL (SELECT coalesce((SELECT nama_tenaga FROM migrasi.map_dokter WHERE alias = lower(btrim(coalesce(s.dokter,'')))),
                                      btrim(coalesce(s.dokter,''))) AS nm) b
  LEFT JOIN LATERAL (SELECT t.id_tenaga_medis FROM tenaga_medis t
                     WHERE t.id_klinik = migrasi.klinik_aktif() AND t.jenis_tenaga IN ('dokter','bidan') AND lower(t.nama) = lower(b.nm)
                     ORDER BY t.id_tenaga_medis LIMIT 1) dk ON true
), e AS (
  SELECT d.*,
         -- NIK dipakai hanya bila 16 digit DAN digit 7-12 cocok dengan tgl_lahir/jenis kelamin (aturan cek_data C)
         coalesce(nik_mentah ~ '^[0-9]{16}$'
                  AND substr(nik_mentah,11,2) = to_char(tgl_lahir,'YY')
                  AND substr(nik_mentah, 9,2) = to_char(tgl_lahir,'MM')
                  AND substr(nik_mentah, 7,2)::int = extract(day FROM tgl_lahir)::int + CASE WHEN jk = 'perempuan' THEN 40 ELSE 0 END, false) AS nik_ok,
         (status_teks = 'batal')                                        AS batal,
         CASE status_teks WHEN 'lunas' THEN 'lunas' WHEN 'belum' THEN 'belum lunas' WHEN 'batal' THEN 'batal' END AS status_kode,
         (bpjs_digit ~ '^[0-9]{13}$')                                   AS bpjs_ok,
         CASE WHEN qty_teks = '' THEN 1 WHEN qty_teks ~ '^[0-9]{1,3}$' AND qty_teks::int > 0 THEN qty_teks::int END AS qty,
         CASE WHEN harga_teks ~ '^[0-9]{1,9}$' THEN harga_teks::bigint END AS harga_in,
         CASE WHEN bayar_teks ~ '^[0-9]{1,10}$' THEN bayar_teks::bigint END AS bayar,
         (SELECT k.tgl_bergabung FROM klinik k WHERE k.id_klinik = migrasi.klinik_aktif()) AS tgl_gabung
  FROM d
), f AS (
  SELECT e.*,
         CASE WHEN nik_ok THEN nik_mentah END                           AS nik,
         -- satu pasien = satu no_rm_lama (kunci register); bila no_rm_lama kosong, dipakai NIK yang valid
         coalesce(CASE WHEN rm_lama <> '' THEN 'R' || rm_lama END, CASE WHEN nik_ok THEN 'N' || nik_mentah END) AS kunci,
         coalesce(harga_in, tarif)                                      AS harga,
         -- pasien lama dikenali dari NIK; bila tak ada NIK, dari no_rm_lama yang sudah pernah dimigrasi (batch aktif) di klinik ini
         coalesce(
           CASE WHEN nik_ok THEN (SELECT p.id_pasien FROM pasien p WHERE p.id_klinik = migrasi.klinik_aktif() AND p.nik = e.nik_mentah) END,
           CASE WHEN rm_lama <> '' THEN (SELECT j.id_pasien FROM migrasi.jejak j JOIN migrasi.batch bt USING (batch_id)
                                         WHERE bt.id_klinik = migrasi.klinik_aktif() AND bt.dibatalkan_pada IS NULL AND j.no_rm_lama = e.rm_lama
                                         ORDER BY j.batch_id, j.no_lama LIMIT 1) END
         ) AS id_pasien_baris
  FROM e
), g AS (
  SELECT f.*,
         -- baris tanpa NIK valid ikut pasien yang sama bila baris lain pada kunci yang sama cocok dengan pasien lama
         max(id_pasien_baris) OVER (PARTITION BY kunci)                 AS id_pasien_lama,
         qty * harga                                                    AS total,
         row_number() OVER (PARTITION BY no_lama ORDER BY urut)         AS rn_no,
         row_number() OVER (PARTITION BY kunci, tgl_kunj, id_tenaga_medis ORDER BY urut) AS rn_kunj
  FROM f
)
SELECT g.*,
  concat_ws('; ',
    CASE WHEN no_lama = ''                                     THEN 'no_lama kosong' END,
    CASE WHEN no_lama <> '' AND rn_no > 1                      THEN 'no_lama dobel di berkas' END,
    CASE WHEN nama = ''                                        THEN 'nama kosong' END,
    CASE WHEN jk IS NULL                                       THEN 'jenis_kelamin tidak dikenal' END,
    CASE WHEN tgl_lahir IS NULL                                THEN 'tgl_lahir kosong/tidak valid'
         WHEN tgl_lahir > current_date                         THEN 'tgl_lahir di masa depan' END,
    CASE WHEN kunci IS NULL                                    THEN 'identitas pasien kosong (NIK tidak valid dan no_rm_lama kosong)' END,
    CASE WHEN tgl_kunj IS NULL                                 THEN 'tgl_kunjungan tidak valid'
         WHEN tgl_kunj > current_date                          THEN 'tgl_kunjungan di masa depan'
         WHEN tgl_kunj < tgl_gabung                            THEN 'tgl_kunjungan sebelum klinik bergabung (' || tgl_gabung || ')'
         WHEN tgl_lahir IS NOT NULL AND tgl_kunj < tgl_lahir   THEN 'tgl_kunjungan lebih awal dari tgl_lahir' END,
    CASE WHEN id_tenaga_medis IS NULL                          THEN 'dokter/bidan tidak dikenal: "' || dokter_teks || '"' END,
    CASE WHEN status_kode IS NULL                              THEN 'status_bayar tidak dikenal: "' || status_teks || '"' END,
    CASE WHEN NOT batal AND id_layanan IS NULL                 THEN 'layanan tidak dikenal: "' || layanan_teks || '"' END,
    CASE WHEN NOT batal AND qty IS NULL                        THEN 'qty tidak valid: "' || qty_teks || '"' END,
    CASE WHEN NOT batal AND harga_teks <> '' AND harga_in IS NULL THEN 'harga_satuan tidak valid' END,
    CASE WHEN NOT batal AND keluhan IS NULL                    THEN 'keluhan kosong' END,
    CASE WHEN NOT batal AND diagnosis IS NULL                  THEN 'diagnosis kosong' END,
    CASE WHEN status_kode = 'lunas' AND metode_map IS NULL     THEN 'metode_bayar tidak dikenal: "' || metode_teks || '"' END,
    CASE WHEN status_kode = 'lunas' AND total IS NOT NULL AND bayar IS DISTINCT FROM total
                                                               THEN 'jumlah_bayar lunas (' || coalesce(bayar::text,'kosong') || ') tidak sama dengan total tagihan (' || total || ')' END,
    CASE WHEN rn_kunj > 1                                      THEN 'kunjungan dobel di berkas (pasien, tanggal, dokter sama)' END,
    CASE WHEN id_pasien_lama IS NOT NULL AND tgl_kunj IS NOT NULL AND EXISTS (
           SELECT 1 FROM kunjungan x WHERE x.id_klinik = migrasi.klinik_aktif() AND x.id_pasien = g.id_pasien_lama
              AND x.id_tenaga_medis = g.id_tenaga_medis AND (x.tgl_kunjungan AT TIME ZONE 'Asia/Jakarta')::date = g.tgl_kunj)
                                                               THEN 'kunjungan sudah ada di database' END,
    CASE WHEN id_pasien_lama IS NOT NULL AND tgl_kunj IS NOT NULL AND tgl_kunj < (SELECT tgl_registrasi FROM pasien WHERE id_pasien = g.id_pasien_lama)
                                                               THEN 'tgl_kunjungan lebih awal dari tgl_registrasi pasien yang sudah ada' END
  ) AS alasan,
  concat_ws('; ',
    CASE WHEN nik_mentah <> '' AND NOT nik_ok AND tgl_lahir IS NOT NULL AND jk IS NOT NULL
                                                               THEN 'NIK tidak valid/tidak cocok tgl_lahir-jenis kelamin, dikosongkan' END,
    CASE WHEN tgl_lahir_rusak                                  THEN 'tgl_lahir tidak terbaca' END,
    CASE WHEN telp_rusak                                       THEN 'no_telepon tidak valid dikosongkan' END,
    CASE WHEN bpjs_isi AND NOT bpjs_ok                         THEN 'no_bpjs bukan 13 digit dikosongkan' END,
    CASE WHEN penjamin_map IS NULL                             THEN 'penjamin kosong/tidak dikenal -> umum' END,
    CASE WHEN qty_teks = '' AND NOT batal                      THEN 'qty kosong -> 1' END,
    CASE WHEN NOT batal AND harga_in IS NULL AND tarif IS NOT NULL THEN 'harga kosong -> tarif layanan saat ini' END,
    CASE WHEN NOT batal AND harga_in IS NOT NULL AND tarif IS NOT NULL AND harga_in <> tarif
                                                               THEN 'harga lama ' || harga_in || ' berbeda dari tarif sekarang ' || tarif::bigint END,
    CASE WHEN status_kode = 'lunas' AND (tgl_bayar IS NULL OR tgl_bayar < tgl_kunj)
                                                               THEN 'tgl_bayar kosong/lebih awal dari kunjungan -> tanggal kunjungan' END,
    CASE WHEN status_kode = 'batal' AND (keluhan IS NOT NULL OR diagnosis IS NOT NULL)
                                                               THEN 'kunjungan batal: keluhan/diagnosis tidak dimigrasi' END
  ) AS catatan
FROM g;

-- ---------------------------------------------------------------------
-- 2. CATAT BATCH + BARIS DITOLAK
-- ---------------------------------------------------------------------
INSERT INTO migrasi.batch (batch_id, id_klinik, baris_sumber, baris_masuk, baris_ditolak)
SELECT migrasi.batch_aktif(), migrasi.klinik_aktif(), count(*),
       count(*) FILTER (WHERE alasan = ''), count(*) FILTER (WHERE alasan <> '')
FROM _bersih;

INSERT INTO migrasi.tolak (batch_id, no_lama, alasan, baris_asli)
SELECT migrasi.batch_aktif(), no_lama, alasan, baris_asli FROM _bersih WHERE alasan <> '' ORDER BY urut;

-- Baris yang masuk, dilengkapi nomor antrian, waktu, dan akun pelaku
CREATE TEMP TABLE _ok ON COMMIT DROP AS
SELECT b.*,
       (b.tgl_kunj + time '08:00'
          + ((row_number() OVER (PARTITION BY b.id_tenaga_medis, b.tgl_kunj ORDER BY b.urut) - 1) * interval '10 minutes')
       ) AT TIME ZONE 'Asia/Jakarta'                                   AS ts_kunj,
       coalesce((SELECT max(x.no_antrian) FROM kunjungan x
                 WHERE x.id_klinik = migrasi.klinik_aktif() AND x.id_tenaga_medis = b.id_tenaga_medis
                   AND (x.tgl_kunjungan AT TIME ZONE 'Asia/Jakarta')::date = b.tgl_kunj), 0)
         + row_number() OVER (PARTITION BY b.id_tenaga_medis, b.tgl_kunj ORDER BY b.urut) AS no_antrian
FROM _bersih b WHERE b.alasan = '';

-- ---------------------------------------------------------------------
-- 3. MUAT KE TABEL INTI (urutan induk -> anak)
-- ---------------------------------------------------------------------
-- 3a. Pasien baru: satu per kunci pasien; identitas dari baris pertama, registrasi = kunjungan paling awal
CREATE TEMP TABLE _pasien ON COMMIT DROP AS
SELECT x.*, 'RM-' || lpad((coalesce((SELECT max(substr(no_rm,4)::int) FROM pasien WHERE id_klinik = migrasi.klinik_aktif() AND no_rm ~ '^RM-[0-9]{5}$'), 0)
                           + row_number() OVER (ORDER BY x.urut))::text, 5, '0') AS no_rm
FROM (SELECT kunci, urut, nama, tgl_lahir, jk, alamat, telp, bpjs_digit, bpjs_ok, tgl_registrasi,
             -- NIK unik per klinik: bila dua pasien berbeda di berkas memakai NIK sama, yang kedua dikosongkan
             CASE WHEN row_number() OVER (PARTITION BY nik ORDER BY urut) = 1 THEN nik END AS nik
      FROM (SELECT DISTINCT ON (kunci) kunci, urut, nik, nama, tgl_lahir, jk, alamat, telp, bpjs_digit, bpjs_ok,
                   min(tgl_kunj) OVER (PARTITION BY kunci) AS tgl_registrasi
            FROM _ok WHERE id_pasien_lama IS NULL
            ORDER BY kunci, (nik IS NULL), urut) y) x;

INSERT INTO pasien (id_klinik, no_rm, nik, nama, tgl_lahir, jenis_kelamin, alamat, no_telepon, no_bpjs, tgl_registrasi, status_aktif)
SELECT migrasi.klinik_aktif(), no_rm, nik, left(nama,150), tgl_lahir, jk, alamat, telp,
       CASE WHEN bpjs_ok THEN bpjs_digit END, tgl_registrasi, true
FROM _pasien ORDER BY urut;

CREATE TEMP TABLE _pid ON COMMIT DROP AS
SELECT k.urut, coalesce(k.id_pasien_lama, p.id_pasien) AS id_pasien, (k.id_pasien_lama IS NULL) AS pasien_baru
FROM _ok k
LEFT JOIN _pasien np ON np.kunci = k.kunci AND k.id_pasien_lama IS NULL
LEFT JOIN pasien p   ON p.id_klinik = migrasi.klinik_aktif() AND p.no_rm = np.no_rm;

-- 3b. Kunjungan
INSERT INTO kunjungan (id_klinik, id_pasien, id_tenaga_medis, id_akun, tgl_kunjungan, no_antrian,
                       jenis_pendaftaran, jenis_penjamin, status_kunjungan)
SELECT migrasi.klinik_aktif(), i.id_pasien, k.id_tenaga_medis,
       (SELECT min(id_akun) FROM akun_pengguna WHERE id_klinik = migrasi.klinik_aktif() AND peran = 'petugas pendaftaran' AND status_akun = 'aktif'),
       k.ts_kunj, k.no_antrian, 'onsite', coalesce(k.penjamin_map, 'umum'),
       CASE WHEN k.batal THEN 'batal' ELSE 'selesai' END
FROM _ok k JOIN _pid i USING (urut) ORDER BY k.urut;

CREATE TEMP TABLE _kid ON COMMIT DROP AS
SELECT k.urut, kj.id_kunjungan
FROM _ok k JOIN _pid i USING (urut)
JOIN kunjungan kj ON kj.id_klinik = migrasi.klinik_aktif() AND kj.id_pasien = i.id_pasien
                 AND kj.id_tenaga_medis = k.id_tenaga_medis AND kj.tgl_kunjungan = k.ts_kunj;

INSERT INTO migrasi.jejak (batch_id, no_lama, id_pasien, pasien_baru, id_kunjungan, no_rm_lama, catatan)
SELECT migrasi.batch_aktif(), k.no_lama, i.id_pasien, i.pasien_baru, d.id_kunjungan, nullif(k.rm_lama,''), nullif(k.catatan,'')
FROM _ok k JOIN _pid i USING (urut) JOIN _kid d USING (urut);

-- 3c. Rekam medis (kunjungan batal tidak punya rekam medis)
INSERT INTO rekam_medis (id_klinik, id_kunjungan, id_tenaga_medis, keluhan, diagnosis, tindakan, catatan, tgl_dibuat)
SELECT migrasi.klinik_aktif(), d.id_kunjungan, k.id_tenaga_medis, k.keluhan, k.diagnosis, k.tindakan,
       'Dimigrasi dari register lama (batch ' || migrasi.batch_aktif() || ', no ' || k.no_lama || ')', k.ts_kunj
FROM _ok k JOIN _kid d USING (urut) WHERE NOT k.batal ORDER BY k.urut;

-- 3d. Tagihan, rincian (satu layanan), dan pembayaran untuk kunjungan yang tidak batal
INSERT INTO tagihan (id_klinik, id_kunjungan, tgl_tagihan, total, status_tagihan)
SELECT migrasi.klinik_aktif(), d.id_kunjungan, k.ts_kunj + interval '1 hour', k.total, k.status_kode
FROM _ok k JOIN _kid d USING (urut) WHERE NOT k.batal ORDER BY k.urut;

INSERT INTO detail_tagihan (id_klinik, id_tagihan, id_layanan, deskripsi, qty, harga_satuan, subtotal)
SELECT migrasi.klinik_aktif(), t.id_tagihan, k.id_layanan, left(k.nama_layanan,200), k.qty, k.harga, k.qty * k.harga
FROM _ok k JOIN _kid d USING (urut)
JOIN tagihan t ON t.id_klinik = migrasi.klinik_aktif() AND t.id_kunjungan = d.id_kunjungan
WHERE NOT k.batal ORDER BY k.urut;

INSERT INTO pembayaran (id_klinik, id_tagihan, id_akun, tgl_bayar, jumlah_bayar, metode_bayar)
SELECT migrasi.klinik_aktif(), t.id_tagihan,
       (SELECT min(id_akun) FROM akun_pengguna WHERE id_klinik = migrasi.klinik_aktif() AND peran = 'kasir' AND status_akun = 'aktif'),
       greatest(((CASE WHEN k.tgl_bayar >= k.tgl_kunj THEN k.tgl_bayar ELSE k.tgl_kunj END) + time '12:00') AT TIME ZONE 'Asia/Jakarta', t.tgl_tagihan),
       k.total, k.metode_map
FROM _ok k JOIN _kid d USING (urut)
JOIN tagihan t ON t.id_klinik = migrasi.klinik_aktif() AND t.id_kunjungan = d.id_kunjungan
WHERE k.status_kode = 'lunas' ORDER BY k.urut;

-- 3e. Jejak audit (append-only): satu baris per batch, oleh admin klinik
INSERT INTO audit_log (id_klinik, id_akun, aksi, entitas, id_entitas, alamat_ip)
SELECT migrasi.klinik_aktif(), min(id_akun), 'tambah', left('migrasi:' || migrasi.batch_aktif(), 50), NULL, '0.0.0.0'
FROM akun_pengguna WHERE id_klinik = migrasi.klinik_aktif() AND peran = 'admin klinik' AND status_akun = 'aktif';

-- ---------------------------------------------------------------------
-- 4. LAPORAN SINGKAT
-- ---------------------------------------------------------------------
SELECT batch_id, id_klinik, baris_sumber, baris_masuk, baris_ditolak FROM migrasi.batch WHERE batch_id = migrasi.batch_aktif();
COMMIT;
