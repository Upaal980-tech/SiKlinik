#!/usr/bin/env bash
# ============================================================
# SiKlinik - SKRIP BACKUP (PostgreSQL 14+)
#
# Membuat backup logis penuh (pg_dump format custom, terkompresi), lalu:
#   1. menulis ke berkas sementara (.partial) dan baru dinamai final bila sukses,
#   2. memverifikasi isi arsip dengan pg_restore --list,
#   3. membuat checksum SHA-256,
#   4. menghapus backup yang lebih tua dari RETENSI_HARI,
#   5. mencatat semua langkah ke berkas log.
# Hanya satu backup berjalan pada satu waktu (flock).
#
# Konfigurasi lewat variabel lingkungan (semua opsional):
#   PGHOST PGPORT PGUSER   koneksi (kata sandi: pakai ~/.pgpass atau PGPASSFILE,
#                          JANGAN menaruh kata sandi di skrip ini)
#   PGDATABASE             nama database (default: siklinik)
#   BACKUP_DIR             folder tujuan (default: ./backup)
#   RETENSI_HARI           lama simpan, hari (default: 14)
#
# Contoh jalankan harian pukul 01:30 (crontab -e):
#   30 1 * * * PGUSER=siklinik_backup BACKUP_DIR=/var/backups/siklinik /opt/siklinik/siklinik_backup.sh
#
# Kode keluar: 0 sukses; 1 konfigurasi/alat; 2 pg_dump gagal; 3 verifikasi gagal; 4 backup lain berjalan.
#
# Catatan keamanan: berkas backup berisi data medis dan identitas pasien.
# Simpan di disk terenkripsi, batasi izin (skrip ini membuat folder 700 dan
# berkas 600), dan salin ke lokasi lain (di luar server) secara berkala.
# ============================================================
set -Eeuo pipefail

DB="${PGDATABASE:-siklinik}"
DIR="${BACKUP_DIR:-./backup}"
RETENSI="${RETENSI_HARI:-14}"
STAMP="$(date +%Y%m%d_%H%M%S)"
NAMA="siklinik_${DB}_${STAMP}.dump"
LOG="${DIR}/backup.log"

log() { printf '%s [%s] %s\n' "$(date '+%F %T')" "$1" "$2" | tee -a "$LOG" >&2; }

for alat in pg_dump pg_restore sha256sum find flock; do
  command -v "$alat" >/dev/null 2>&1 || { echo "Alat '$alat' tidak ditemukan" >&2; exit 1; }
done
[[ "$RETENSI" =~ ^[0-9]+$ && "$RETENSI" -ge 1 ]] || { echo "RETENSI_HARI harus bilangan bulat >= 1" >&2; exit 1; }

umask 077
mkdir -p "$DIR"; chmod 700 "$DIR"

# Cegah dua backup berjalan bersamaan
exec 9>"${DIR}/.backup.lock"
flock -n 9 || { log ERROR "Backup lain sedang berjalan, dibatalkan"; exit 4; }

PARTIAL="${DIR}/${NAMA}.partial"
trap 'rm -f "$PARTIAL"' EXIT
trap 'log ERROR "Gagal pada baris $LINENO"' ERR

log INFO "Mulai backup database '${DB}' ke ${DIR}/${NAMA}"

# -Fc: custom (terkompresi, dapat dipulihkan sebagian); --no-owner agar dapat dipulihkan oleh pengguna lain.
if ! pg_dump --format=custom --no-owner --compress=6 --file="$PARTIAL" "$DB" 2>>"$LOG"; then
  log ERROR "pg_dump gagal"; exit 2
fi

# Verifikasi: arsip dapat dibaca dan memuat 19 tabel SiKlinik
if ! pg_restore --list "$PARTIAL" > "${PARTIAL}.list" 2>>"$LOG"; then
  rm -f "${PARTIAL}.list"; log ERROR "Verifikasi gagal: arsip tidak dapat dibaca"; exit 3
fi
JUMLAH_TABEL="$(grep -c ' TABLE DATA ' "${PARTIAL}.list" || true)"
rm -f "${PARTIAL}.list"
if [[ "$JUMLAH_TABEL" -lt 19 ]]; then
  log ERROR "Verifikasi gagal: data tabel hanya ${JUMLAH_TABEL} (diharapkan 19)"; exit 3
fi

mv "$PARTIAL" "${DIR}/${NAMA}"
( cd "$DIR" && sha256sum "$NAMA" > "${NAMA}.sha256" )
UKURAN="$(du -h "${DIR}/${NAMA}" | cut -f1)"
log INFO "Backup sukses: ${NAMA} (${UKURAN}, ${JUMLAH_TABEL} tabel data terverifikasi)"

# Retensi: hapus backup dan checksum yang lebih tua dari RETENSI hari
HAPUS="$(find "$DIR" -maxdepth 1 -type f \( -name 'siklinik_*.dump' -o -name 'siklinik_*.dump.sha256' \) \
           -mtime +"$RETENSI" -print -delete | wc -l)"
log INFO "Retensi ${RETENSI} hari: ${HAPUS} berkas lama dihapus"
echo "${DIR}/${NAMA}"
