# SiKlinik

SiKlinik adalah sistem informasi klinik yang menghubungkan pendaftaran, pemeriksaan, apotek, dan kasir. Dokumen ini menjelaskan proses lama (As-Is), proses usulan (To-Be), dan kebutuhan penggunanya.

## Isi Dokumen

| File | Isi |
| --- | --- |
| `BPMN_As-Is_SiKlinik.png` | Proses yang berjalan saat ini (manual) |
| `BPMN_To-Be_Pendaftaran_SiKlinik.svg` | Usulan proses pendaftaran pasien |
| `BPMN_To-Be_Pemeriksaan_Pembayaran_SiKlinik.svg` | Usulan proses pemeriksaan sampai pembayaran |
| `user-story.md` | User story, kriteria penerimaan, dan ketelusuran |

## 1. Proses As-Is (Saat Ini)

![BPMN As-Is](BPMN_As-Is_SiKlinik.png)

1. Pasien datang dan menyampaikan keluhan.
2. Petugas pendaftaran mencatat identitas di buku atau Excel, lalu memverifikasinya secara manual.
3. Dokter memeriksa pasien, mencatat hasilnya di file atau kertas, lalu menulis resep manual.
4. Apotek mengecek stok secara manual dan menyiapkan obat.
5. Kasir memasukkan ulang data pasien dan menghitung biaya secara manual.
6. Pasien membayar tagihan.

**Kelemahan proses ini:**
- Data dicatat di tempat terpisah sehingga rawan ganda dan tidak konsisten.
- Kasir harus memasukkan ulang data, sehingga lambat dan rawan salah hitung.
- Rekam medis di kertas atau file sulit dilindungi dan dilacak aksesnya.
- Stok obat rawan tidak akurat.

## 2. Proses To-Be: Pendaftaran

![BPMN Pendaftaran](BPMN_To-Be_Pendaftaran_SiKlinik.svg)

1. Pasien datang dan menyebutkan identitas.
2. Petugas mencari pasien berdasarkan nama, NIK, atau nomor rekam medis (RM).
3. Jika pasien **tidak ditemukan**, petugas mengisi data pasien baru. Sistem mengecek duplikat (NIK, atau nama + tanggal lahir) dan menerbitkan nomor RM.
4. Jika pasien **ditemukan**, proses langsung ke langkah berikutnya.
5. Petugas memilih dokter dan jenis layanan (onsite atau online).
6. Sistem membuat kunjungan dan nomor antrean dengan status **Menunggu dokter**.
7. Pasien menunggu dipanggil.

## 3. Proses To-Be: Pemeriksaan sampai Pembayaran

![BPMN Pemeriksaan dan Pembayaran](BPMN_To-Be_Pemeriksaan_Pembayaran_SiKlinik.svg)

1. Pasien dipanggil.
2. Dokter mengisi rekam medis, memilih layanan, dan membuat e-resep jika perlu.
3. Sistem menyimpan data dan mencatat log akses rekam medis.
4. Jika **ada resep**, apoteker menyerahkan obat dengan cek stok, dan stok dipotong per batch.
5. Tagihan layanan dan obat dihitung. Jika tidak ada resep, proses langsung ke tahap ini.
6. Kasir menerima pembayaran.
7. Sistem mencatat pembayaran, mengubah status menjadi **Selesai**, dan mencetak struk.

**Urutan status kunjungan:**
`Menunggu dokter` → `Menunggu obat` (jika ada resep) → `Menunggu bayar` → `Selesai`

## 4. Perbandingan As-Is dan To-Be

| Aspek | As-Is | To-Be |
| --- | --- | --- |
| Data pasien | Buku atau Excel | Satu data dengan nomor RM unik |
| Rekam medis | File atau kertas | Digital, akses tercatat |
| Resep | Ditulis manual | E-resep |
| Stok obat | Dicek manual | Dicek sistem, dipotong per batch |
| Tagihan | Input ulang dan hitung manual | Dihitung dari layanan dan obat |

## 5. Pengguna dan Fitur Utama

| Peran | Kebutuhan | User story |
| --- | --- | --- |
| Petugas pendaftaran | Mendaftarkan pasien dan membuat antrean | US01, US02 |
| Dokter | Mengisi rekam medis dan membuat e-resep | US03, US04 |
| Apoteker | Menyerahkan obat dengan cek stok | US05 |
| Kasir | Memproses tagihan dan pembayaran | US06 |
| Semua pengguna | Masuk dengan akun dan MFA | US07 |
| Manajer | Melihat dashboard dan log akses | US08 |

Rincian kriteria penerimaan ada di [`user-story.md`](user-story.md).

## 6. Keamanan

- Login memakai kode klinik, username, kata sandi, dan kode 6 digit (MFA).
- Akun nonaktif ditolak.
- Menu dan data dibatasi sesuai klinik dan peran pengguna.
- Isi rekam medis tidak dapat dilihat oleh peran selain dokter.
- Pembukaan dan pembuatan rekam medis tercatat di log akses.

## Sumber

Laporan Akhir ASP Kelompok 5, Bab IV.2 dan Bab VII.
