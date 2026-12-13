# P15 · Backup Terjadwal SiKlinik

**Tanggal:** 4 Desember 2026  
**Status:** Aktif  
**Metode:** GitHub Actions (Scheduled Backup)  
**Database:** Supabase  
**Jadwal:** Harian, pukul 02.00 WIB  
**Retensi Artefak:** 7 Hari

---

## 1. Keputusan Implementasi

Backup terjadwal menggunakan GitHub Actions harian, bukan dengan melakukan upgrade ke Supabase Pro.

Keputusan ini diambil berdasarkan beberapa pertimbangan:

1. Supabase Free tidak menyediakan backup harian otomatis.
2. GitHub Actions sudah tersedia untuk repository sehingga tidak menambah biaya layanan.
3. Skrip backup logis yang telah diuji dapat digunakan kembali.
4. Artefak backup disimpan selama 7 hari, yang dinilai cukup untuk kebutuhan akademik.

### 1.1 Pertimbangan dan Konsekuensi

Implementasi backup melalui GitHub Actions memiliki beberapa batasan yang perlu diperhatikan:

- Backup berisi data pengujian. Data pribadi mentah tidak boleh disimpan.
- Artefak hanya dapat diakses oleh collaborator repository.
- Repository tidak boleh diubah menjadi publik apabila masih menyimpan data sensitif.
- Retensi 7 hari bukan kebijakan yang direkomendasikan untuk lingkungan produksi.
- Untuk kebutuhan produksi, disarankan menggunakan Supabase Pro atau object storage terpisah.

---

## 2. Konfigurasi Workflow

Workflow backup dijalankan menggunakan GitHub Actions dengan konfigurasi yang disimpan pada file berikut:

**File:** `.github/workflows/p15-backup.yml`

### 2.1 Detail Konfigurasi

| Komponen | Konfigurasi |
|---|---|
| Workflow | P15 scheduled backup |
| File Workflow | `.github/workflows/p15-backup.yml` |
| Jadwal | Setiap hari pukul 19.00 UTC |
| Waktu Indonesia | 02.00 WIB |
| Manual Trigger | `workflow_dispatch` |
| Perintah Backup | `python 08_Source/db/backup_restore.py backup --out backup` |
| Nama Artefak | `growpath-backup-<run_number>` |
| Retensi Artefak | 7 hari |
| Database Secret | `DATABASE_URL` |

### 2.2 Mekanisme Workflow

Workflow memiliki dua mekanisme pemicu:

1. **Scheduled Trigger**

   Backup dijalankan secara otomatis setiap hari pukul 19.00 UTC atau 02.00 WIB.

2. **Manual Trigger**

   Workflow dapat dijalankan secara manual melalui menu Actions menggunakan fitur `workflow_dispatch`.

Apabila secret `DATABASE_URL` belum tersedia, workflow akan melewati proses backup dengan menampilkan pesan informasi, bukan langsung menghasilkan kegagalan.

---

## 3. Cara Mengaktifkan Backup Terjadwal

Konfigurasi backup dilakukan melalui GitHub repository.

### 3.1 Menambahkan Database Secret

1. Membuka repository GitHub.
2. Masuk ke menu **Settings**.
3. Memilih **Secrets and variables**.
4. Membuka menu **Actions**.
5. Menambahkan repository secret dengan nama `DATABASE_URL`.
6. Mengisi nilainya menggunakan connection string Supabase.

**Catatan Keamanan:**

Nilai secret tidak boleh dimasukkan ke dalam repository, issue, pull request, maupun dokumen publik.

### 3.2 Menjalankan Workflow Secara Manual

1. Membuka tab **Actions** pada repository GitHub.
2. Memilih workflow **P15 scheduled backup**.
3. Menekan tombol **Run workflow**.
4. Memeriksa log hasil eksekusi.
5. Mengunduh artefak backup yang dihasilkan.
6. Menyimpan tangkapan layar dan nomor run pada folder `07_Evidence/P15/`.

---

## 4. Bukti Eksekusi Backup Pertama

Backup pertama berhasil dijalankan pada 5 Desember 2026.

### 4.1 Hasil Backup

| Butir | Hasil |
|---|---|
| Waktu | 5 Desember 2026, 00.33 WIB |
| Run | [GitHub Actions Run #47388274715](https://github.com/ayato1110/growpath-architecture/actions/runs/47388274715) |
| Status | Success |
| Durasi | Sekitar 29 detik |
| Artefak | `growpath-backup-1` |
| Ukuran Artefak | 21.950 byte |
| Retensi | 7 hari |
| Jumlah Tabel | 23 tabel |
| Secret | `DATABASE_URL` tidak tampil di log |
| Restore Artefak | Berhasil |
| Hasil Verifikasi | 23 tabel, 0 perbedaan |
| Durasi Restore | 28,8 detik |

### 4.2 Bukti Dokumentasi

Hasil eksekusi pertama didokumentasikan pada:

`07_Evidence/P15/BACKUP-RUN-20261205.txt`

Hasil pengujian pemulihan artefak didokumentasikan pada:

`07_Evidence/P15/BACKUP-ARTIFACT-RESTORE-20261205.txt`

Jadwal backup berikutnya berjalan secara otomatis setiap hari pukul 19.00 UTC atau 02.00 WIB.

Pengujian restore dari artefak GitHub juga telah berhasil dilakukan pada 5 Desember 2026 dengan hasil 23 tabel, 0 perbedaan, dan waktu pemulihan 28,8 detik.

---

## 5. Prosedur Pemulihan (Restore)

Prosedur restore digunakan untuk memulihkan database menggunakan artefak backup yang telah dihasilkan oleh GitHub Actions.

### 5.1 Langkah Pemulihan

1. Membuka GitHub Actions dan memilih workflow backup.
2. Mengunduh artefak backup yang dibutuhkan.
3. Mengekstrak artefak ke folder kerja.
4. Menjalankan perintah restore berikut:

```bash
python 08_Source/db/restore_new_database.py --source <folder> --database growpath_restore_drill_YYYYMMDD
