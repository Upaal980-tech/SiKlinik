#!/usr/bin/env bash
# ============================================================
# SiKlinik - SKRIP RESTORE / UJI PEMULIHAN (PostgreSQL 14+)
#
# Memulihkan backup dari siklinik_backup.sh ke database BARU, lalu menjalankan
# siklinik_cek_data.sql (bila ada di folder yang sama) untuk memastikan data
# pulih utuh. Backup yang tidak pernah diuji pulih belum dapat disebut backup:
# jalankan skrip ini berkala (mis. bulanan) ke database uji.
#
# Pemakaian:
#   ./siklinik_restore.sh <berkas.dump> <nama_database_tujuan>
#
# Keamanan: database tujuan HARUS belum ada (skrip tidak menimpa database).
# Untuk memulihkan ke produksi setelah musibah, buat database kosong baru,
# pulihkan ke sana, periksa hasilnya, baru alihkan aplikasi.
# Koneksi memakai PGHOST/PGPORT/PGUSER dan ~/.pgpass seperti pada backup.
# ============================================================
set -Eeuo pipefail

[[ $# -eq 2 ]] || { echo "Pemakaian: $0 <berkas.dump> <database_tujuan>" >&2; exit 1; }
BERKAS="$1"; TUJUAN="$2"
[[ -f "$BERKAS" ]] || { echo "Berkas tidak ditemukan: $BERKAS" >&2; exit 1; }
[[ "$TUJUAN" =~ ^[a-z][a-z0-9_]{0,62}$ ]] || { echo "Nama database tidak valid (huruf kecil, angka, garis bawah)" >&2; exit 1; }
for alat in psql pg_restore createdb sha256sum; do
  command -v "$alat" >/dev/null 2>&1 || { echo "Alat '$alat' tidak ditemukan" >&2; exit 1; }
done
FOLDER="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 1. Verifikasi checksum bila tersedia
if [[ -f "${BERKAS}.sha256" ]]; then
  ( cd "$(dirname "$BERKAS")" && sha256sum -c "$(basename "${BERKAS}.sha256")" ) \
    || { echo "Checksum TIDAK cocok: berkas rusak/berubah" >&2; exit 2; }
else
  echo "PERINGATAN: ${BERKAS}.sha256 tidak ada, checksum dilewati" >&2
fi

# 2. Pastikan tujuan belum ada
if psql -d postgres -Atqc "SELECT 1 FROM pg_database WHERE datname = '${TUJUAN}'" | grep -q 1; then
  echo "Database '${TUJUAN}' sudah ada. Skrip menolak menimpa. Pilih nama lain atau hapus manual." >&2
  exit 3
fi

# 3. Pulihkan (satu transaksi: gagal di tengah = tidak ada yang setengah pulih)
createdb "$TUJUAN"
if ! pg_restore --exit-on-error --single-transaction --no-owner -d "$TUJUAN" "$BERKAS"; then
  echo "Pemulihan GAGAL. Database '${TUJUAN}' dibiarkan untuk diperiksa; hapus dengan: dropdb ${TUJUAN}" >&2
  exit 4
fi
echo "Pemulihan selesai ke database '${TUJUAN}'."

# 4. Ringkasan jumlah baris
psql -d "$TUJUAN" -Atqc "
  SELECT format('%-20s %s', t, (xpath('/row/c/text()', query_to_xml(format('SELECT COUNT(*) AS c FROM %I', t), false, true, '')))[1]::text)
  FROM unnest(ARRAY['paket_langganan','klinik','akun_pengguna','tenaga_medis','jadwal_dokter','pasien','obat','layanan',
                    'kunjungan','rekam_medis','resep','detail_resep','stok_obat','penyerahan_obat','tagihan',
                    'detail_tagihan','pembayaran','tagihan_langganan','audit_log']) AS t;"

# 5. Cek integritas data
if [[ -f "${FOLDER}/siklinik_cek_data.sql" ]]; then
  echo "--- Ringkasan siklinik_cek_data.sql ---"
  psql -d "$TUJUAN" -q -f "${FOLDER}/siklinik_cek_data.sql" | sed -n '/status | jumlah_pemeriksaan/,/^(/p'
fi
