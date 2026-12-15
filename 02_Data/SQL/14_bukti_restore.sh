#!/usr/bin/env bash
# =====================================================================
# SiKlinik · 14_bukti_restore.sh
# Menghasilkan BUKTI TERDOKUMENTASI uji restore: backup -> restore ke database baru ->
# bandingkan jumlah baris DAN isi data -> uji constraint + cek data di hasil restore ->
# catat durasi terhadap target 15 menit. Seluruh keluaran disimpan ke satu berkas log.
#
# Pakai : PGDATABASE=siklinik BUKTI_DIR=./bukti_restore ./14_bukti_restore.sh
#         (jalankan di staging/lokal, pada SALINAN, saat tidak ada yang menulis data;
#          butuh folder prasyarat/ berisi siklinik_backup.sh, siklinik_restore.sh,
#          siklinik_uji_constraint.sql, siklinik_cek_data.sql dari tugas P-13/P-14)
# Koneksi: variabel standar PGHOST/PGPORT/PGUSER (+ ~/.pgpass), sama seperti skrip backup.
# Hasil : bukti_restore/bukti_restore_<waktu>.log  -> lampirkan ke laporan
#         + screenshot terminal saat dijalankan (bukti visual untuk dosen)
# Opsi  : KEEP_DB=1 mempertahankan database uji (default: dihapus setelah bukti tersimpan)
# =====================================================================
set -uo pipefail
cd "$(dirname "$0")"
DB_NAME="${PGDATABASE:-siklinik}"; DB_UJI="${DB_UJI:-siklinik_restore_test}"
PRA="${PRASYARAT_DIR:-./prasyarat}"
for f in siklinik_backup.sh siklinik_restore.sh siklinik_uji_constraint.sql siklinik_cek_data.sql; do
  [ -f "$PRA/$f" ] || { echo "Berkas prasyarat tidak ada: $PRA/$f" >&2; exit 1; }
done
BUKTI_DIR="${BUKTI_DIR:-./bukti_restore}"; mkdir -p "$BUKTI_DIR"; BUKTI_DIR="$(cd "$BUKTI_DIR" && pwd)"
BACKUP_DIR="$BUKTI_DIR/backup"; mkdir -p "$BACKUP_DIR"
LOG="$BUKTI_DIR/bukti_restore_$(date +%Y%m%d_%H%M%S).log"
export PGDATABASE="$DB_NAME" BACKUP_DIR
psql -X -d postgres -Atqc "select 1 from pg_database where datname='$DB_UJI'" | grep -q 1 \
  && { echo "Database uji '$DB_UJI' sudah ada; hapus (dropdb $DB_UJI) atau set DB_UJI lain." >&2; exit 1; }

{
echo "================ BUKTI UJI RESTORE BACKUP · SiKlinik ================"
echo "Waktu mulai    : $(date '+%F %T %Z')"
echo "Dijalankan oleh: $(whoami)@$(hostname)"
echo "Server DB      : $(psql -X -d "$DB_NAME" -tAc 'select version()')"
echo "Database sumber: $DB_NAME  ->  database uji: $DB_UJI  (data asli TIDAK disentuh)"
echo "Isi sumber     : $(psql -X -d "$DB_NAME" -tAc "select count(*)||' pasien, '||(select count(*) from kunjungan)||' kunjungan, '||(select count(*) from pembayaran)||' pembayaran, '||(select count(*) from migrasi.batch)||' batch migrasi'  from pasien")"
echo

MULAI=$(date +%s)
echo "--- 1. BACKUP (prasyarat/siklinik_backup.sh)"
FILE=$("$PRA/siklinik_backup.sh") || { echo "RESULT: GAGAL pada backup"; exit 1; }
echo "Berkas : $FILE"
echo "Ukuran : $(du -h "$FILE" | cut -f1)"
echo "SHA-256: $(cut -d' ' -f1 "${FILE}.sha256")"
echo

echo "--- 2. RESTORE ke database baru + bandingkan jumlah baris (prasyarat/siklinik_restore.sh)"
"$PRA/siklinik_restore.sh" "$FILE" "$DB_UJI"; RC_RESTORE=$?
echo

echo "--- 3. PERBANDINGAN ISI DATA (md5 seluruh baris per tabel, sumber vs hasil restore)"
SQL_TABEL="select format('%I.%I', table_schema, table_name) from information_schema.tables
           where table_schema in ('public','migrasi') and table_type='BASE TABLE' order by 1"
BEDA=0; N=0
printf "%-34s %-34s %s\n" tabel md5_sumber hasil
for T in $(psql -X -d "$DB_NAME" -tAc "$SQL_TABEL"); do
  Q="select coalesce(md5(string_agg(x::text, '|' order by x::text)),'kosong') from $T x"
  A=$(psql -X -d "$DB_NAME" -tAc "$Q"); B=$(psql -X -d "$DB_UJI" -tAc "$Q" 2>&1)
  if [ "$A" = "$B" ]; then S=OK; else S="BEDA"; BEDA=1; fi
  printf "%-34s %-34s %s\n" "$T" "$A" "$S"; N=$((N+1))
done
echo "($N tabel dibandingkan)"
echo "Catatan: perbandingan isi valid bila tidak ada yang menulis ke database sumber selama uji."
echo

echo "--- 4. CONSTRAINT, OBJEK, DAN INTEGRITAS DATA di hasil restore"
psql -X -d "$DB_UJI" -tAc "select 'index: '||count(*) from pg_indexes where schemaname='public'"
psql -X -d "$DB_UJI" -tAc "select 'constraint (PK/FK/UQ/CK): '||count(*) from pg_constraint c join pg_namespace n on n.oid=c.connamespace where n.nspname='public'"
psql -X -d "$DB_UJI" -tAc "select 'view: '||count(*) from pg_views where schemaname='public'"
psql -X -d "$DB_UJI" -tAc "select 'fungsi/prosedur: '||count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname in ('public','migrasi')"
psql -X -d "$DB_UJI" -tAc "select 'trigger append-only aktif: '||count(*) from pg_trigger where tgname like 'trg\_%\_append\_only' and tgenabled='O'"
# uji constraint (rollback sendiri, tidak meninggalkan data); baris terakhir = total|lulus|gagal
HASIL_UJI=$(psql -X -d "$DB_UJI" -qAt -F'|' -f "$PRA/siklinik_uji_constraint.sql" 2>&1)
LULUS=$(echo "$HASIL_UJI" | tail -1 | cut -d'|' -f2); GAGAL=$(echo "$HASIL_UJI" | tail -1 | cut -d'|' -f3)
case "$LULUS$GAGAL" in ''|*[!0-9]*) LULUS=0; GAGAL=1;; esac
echo "Uji constraint di hasil restore: $LULUS LULUS, $GAGAL GAGAL (siklinik_uji_constraint.sql)"
# cek data: baris ringkasan berformat STATUS|jumlah_pemeriksaan|total_baris
CEK=$(psql -X -d "$DB_UJI" -qAt -F'|' -f "$PRA/siklinik_cek_data.sql" 2>/dev/null | grep -E '^(OK|ERROR|PERINGATAN)\|[0-9]+\|[0-9]*$')
CEK_OK=$(echo "$CEK" | awk -F'|' '$1=="OK"{print $2}'); CEK_ERR=$(echo "$CEK" | awk -F'|' '$1=="ERROR"{print $2}')
CEK_WARN=$(echo "$CEK" | awk -F'|' '$1=="PERINGATAN"{print $2}')
echo "Cek data di hasil restore (siklinik_cek_data.sql): ${CEK_OK:-0} OK, ${CEK_WARN:-0} PERINGATAN, ${CEK_ERR:-0} ERROR"
echo

DURASI=$(( $(date +%s) - MULAI ))
echo "--- 5. KESIMPULAN"
echo "Durasi total backup + restore + verifikasi : ${DURASI} detik (target restore < 900 detik)"
if [ "$RC_RESTORE" = 0 ] && [ "$BEDA" = 0 ] && [ "$GAGAL" = 0 ] && [ "$LULUS" -gt 0 ] \
   && [ "${CEK_ERR:-0}" = 0 ] && [ -n "$CEK_OK" ] && [ "$DURASI" -lt 900 ]; then
  echo "RESULT: LULUS  restore terbukti: jumlah baris dan isi data identik, constraint utuh, tanpa ERROR integritas, di bawah 15 menit"
  RC=0
else
  echo "RESULT: GAGAL  lihat bagian di atas yang berlabel BEDA/GAGAL/ERROR"; RC=1
fi
echo "Waktu selesai  : $(date '+%F %T %Z')"
exit $RC
} 2>&1 | tee "$LOG"
RC=${PIPESTATUS[0]}

[ "${KEEP_DB:-0}" = 1 ] || dropdb --if-exists "$DB_UJI"
echo "Log bukti tersimpan: $LOG"
exit $RC
