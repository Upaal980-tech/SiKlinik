<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

/**
 * Data demo SiKlinik untuk skema relasional (diturunkan dari data JSON versi lama).
 * Aman dijalankan ulang: jika tabel klinik sudah berisi, seeder berhenti.
 *
 * Jalankan: php artisan db:seed --class=SiklinikDemoSeeder
 */
class SiklinikDemoSeeder extends Seeder
{
    public function run(): void
    {
        if (DB::table('klinik')->exists()) {
            $this->command?->warn('Tabel klinik sudah berisi data, seeder dilewati.');
            return;
        }

        DB::transaction(function () {
        // paket_langganan (3 baris)
        DB::table('paket_langganan')->insert([
            ['id' => 1, 'nama' => 'Basic', 'harga' => 299000, 'maks_pengguna' => 5, 'fitur' => '["Pendaftaran & antrean", "Rekam medis", "Kasir"]', 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'nama' => 'Pro', 'harga' => 599000, 'maks_pengguna' => 15, 'fitur' => '["Semua fitur Basic", "Apotek & stok per batch", "Dashboard manajer"]', 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'nama' => 'Enterprise', 'harga' => 1299000, 'maks_pengguna' => 50, 'fitur' => '["Semua fitur Pro", "Multi-poli", "Impor data & dukungan prioritas"]', 'created_at' => null, 'updated_at' => null],
        ]);

        // klinik (3 baris)
        DB::table('klinik')->insert([
            ['id' => 1, 'paket_langganan_id' => 1, 'kode' => 'medikautama', 'nama' => 'Klinik Medika Utama', 'berlaku_sampai' => '2027-02-06', 'aktif' => 1, 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'paket_langganan_id' => 2, 'kode' => 'sehatsentosa', 'nama' => 'Klinik Sehat Sentosa', 'berlaku_sampai' => '2026-11-13', 'aktif' => 1, 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'paket_langganan_id' => 2, 'kode' => 'terpadu', 'nama' => 'Klinik Terpadu', 'berlaku_sampai' => '2026-11-14', 'aktif' => 1, 'created_at' => null, 'updated_at' => null],
        ]);

        // tagihan_langganan (4 baris)
        DB::table('tagihan_langganan')->insert([
            ['id' => 1, 'klinik_id' => 1, 'jumlah' => 299000, 'jatuh_tempo' => '2026-10-23', 'lunas' => 1, 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'klinik_id' => 1, 'jumlah' => 299000, 'jatuh_tempo' => '2027-02-06', 'lunas' => 0, 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'klinik_id' => 2, 'jumlah' => 599000, 'jatuh_tempo' => '2026-11-13', 'lunas' => 0, 'created_at' => null, 'updated_at' => null],
            ['id' => 4, 'klinik_id' => 3, 'jumlah' => 599000, 'jatuh_tempo' => '2026-11-14', 'lunas' => 0, 'created_at' => null, 'updated_at' => null],
        ]);

        // akun_pengguna (7 baris)
        DB::table('akun_pengguna')->insert([
            ['id' => 1, 'klinik_id' => 3, 'username' => 'pendaftaran', 'nama' => 'Putri Anggraini', 'peran' => 'pendaftaran', 'email' => null, 'mfa_aktif' => 1, 'kata_sandi' => 'c2lrbGluaWsxMjM=', 'aktif' => 1, 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'klinik_id' => 3, 'username' => 'dokter', 'nama' => 'dr. Fajar Nugroho', 'peran' => 'dokter', 'email' => null, 'mfa_aktif' => 1, 'kata_sandi' => 'c2lrbGluaWsxMjM=', 'aktif' => 1, 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'klinik_id' => 3, 'username' => 'dokter2', 'nama' => 'dr. Sinta Maharani', 'peran' => 'dokter', 'email' => null, 'mfa_aktif' => 1, 'kata_sandi' => 'c2lrbGluaWsxMjM=', 'aktif' => 1, 'created_at' => null, 'updated_at' => null],
            ['id' => 4, 'klinik_id' => 3, 'username' => 'apoteker', 'nama' => 'apt. Lina Marlina', 'peran' => 'apoteker', 'email' => null, 'mfa_aktif' => 1, 'kata_sandi' => 'c2lrbGluaWsxMjM=', 'aktif' => 1, 'created_at' => null, 'updated_at' => null],
            ['id' => 5, 'klinik_id' => 3, 'username' => 'kasir', 'nama' => 'Bayu Saputra', 'peran' => 'kasir', 'email' => null, 'mfa_aktif' => 1, 'kata_sandi' => 'c2lrbGluaWsxMjM=', 'aktif' => 1, 'created_at' => null, 'updated_at' => null],
            ['id' => 6, 'klinik_id' => 3, 'username' => 'manajer', 'nama' => 'Ratna Dewi', 'peran' => 'manajer', 'email' => null, 'mfa_aktif' => 1, 'kata_sandi' => 'c2lrbGluaWsxMjM=', 'aktif' => 1, 'created_at' => null, 'updated_at' => null],
            ['id' => 7, 'klinik_id' => null, 'username' => 'admin', 'nama' => 'Tim SiKlinik', 'peran' => 'platform', 'email' => null, 'mfa_aktif' => 1, 'kata_sandi' => 'YWRtaW4xMjM=', 'aktif' => 1, 'created_at' => null, 'updated_at' => null],
        ]);

        // tenaga_medis (3 baris)
        DB::table('tenaga_medis')->insert([
            ['id' => 1, 'klinik_id' => 3, 'akun_pengguna_id' => 2, 'jenis' => 'dokter', 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'klinik_id' => 3, 'akun_pengguna_id' => 3, 'jenis' => 'dokter', 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'klinik_id' => 3, 'akun_pengguna_id' => 4, 'jenis' => 'apoteker', 'created_at' => null, 'updated_at' => null],
        ]);

        // jadwal_dokter (8 baris)
        DB::table('jadwal_dokter')->insert([
            ['id' => 1, 'tenaga_medis_id' => 1, 'hari' => 1, 'jam_mulai' => '08:00:00', 'jam_selesai' => '15:00:00', 'poli' => 'Poli Umum', 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'tenaga_medis_id' => 1, 'hari' => 2, 'jam_mulai' => '08:00:00', 'jam_selesai' => '15:00:00', 'poli' => 'Poli Umum', 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'tenaga_medis_id' => 1, 'hari' => 3, 'jam_mulai' => '08:00:00', 'jam_selesai' => '15:00:00', 'poli' => 'Poli Umum', 'created_at' => null, 'updated_at' => null],
            ['id' => 4, 'tenaga_medis_id' => 1, 'hari' => 4, 'jam_mulai' => '13:00:00', 'jam_selesai' => '20:00:00', 'poli' => 'Poli Umum', 'created_at' => null, 'updated_at' => null],
            ['id' => 5, 'tenaga_medis_id' => 1, 'hari' => 5, 'jam_mulai' => '08:00:00', 'jam_selesai' => '15:00:00', 'poli' => 'Poli Umum', 'created_at' => null, 'updated_at' => null],
            ['id' => 6, 'tenaga_medis_id' => 1, 'hari' => 6, 'jam_mulai' => '08:00:00', 'jam_selesai' => '12:00:00', 'poli' => 'Poli Umum', 'created_at' => null, 'updated_at' => null],
            ['id' => 7, 'tenaga_medis_id' => 2, 'hari' => 1, 'jam_mulai' => '15:00:00', 'jam_selesai' => '20:00:00', 'poli' => 'Poli Umum', 'created_at' => null, 'updated_at' => null],
            ['id' => 8, 'tenaga_medis_id' => 2, 'hari' => 3, 'jam_mulai' => '15:00:00', 'jam_selesai' => '20:00:00', 'poli' => 'Poli Umum', 'created_at' => null, 'updated_at' => null],
        ]);

        // pasien (3 baris)
        DB::table('pasien')->insert([
            ['id' => 1, 'klinik_id' => 3, 'no_rm' => 'RM-000001', 'nik' => '1571012003900001', 'nama' => 'Dinna', 'tanggal_lahir' => '1990-03-20', 'jenis_kelamin' => 'P', 'alamat' => 'Telanaipura, Jambi', 'telepon' => '081200000001', 'created_at' => '2026-10-08 03:00:00', 'updated_at' => null],
            ['id' => 2, 'klinik_id' => 3, 'no_rm' => 'RM-000002', 'nik' => '1571011507880002', 'nama' => 'Rasyid', 'tanggal_lahir' => '1988-07-15', 'jenis_kelamin' => 'L', 'alamat' => 'Kotabaru, Jambi', 'telepon' => '081200000002', 'created_at' => '2026-10-08 03:00:00', 'updated_at' => null],
            ['id' => 3, 'klinik_id' => 3, 'no_rm' => 'RM-000003', 'nik' => '1571014409950003', 'nama' => 'Adinata', 'tanggal_lahir' => '1995-09-04', 'jenis_kelamin' => 'L', 'alamat' => 'Jelutung, Jambi', 'telepon' => '081200000003', 'created_at' => '2026-10-08 03:00:00', 'updated_at' => null],
        ]);

        // layanan (7 baris)
        DB::table('layanan')->insert([
            ['id' => 1, 'klinik_id' => 3, 'nama' => 'Konsultasi Dokter Umum', 'tarif' => 75000, 'kategori' => 'Konsultasi', 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'klinik_id' => 3, 'nama' => 'Konsultasi Dokter Spesialis Anak', 'tarif' => 150000, 'kategori' => 'Konsultasi', 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'klinik_id' => 3, 'nama' => 'Perawatan Luka Ringan', 'tarif' => 60000, 'kategori' => 'Tindakan', 'created_at' => null, 'updated_at' => null],
            ['id' => 4, 'klinik_id' => 3, 'nama' => 'Nebulizer', 'tarif' => 85000, 'kategori' => 'Tindakan', 'created_at' => null, 'updated_at' => null],
            ['id' => 5, 'klinik_id' => 3, 'nama' => 'Pemeriksaan Gula Darah', 'tarif' => 35000, 'kategori' => 'Laboratorium', 'created_at' => null, 'updated_at' => null],
            ['id' => 6, 'klinik_id' => 3, 'nama' => 'Pemeriksaan Kolesterol', 'tarif' => 45000, 'kategori' => 'Laboratorium', 'created_at' => null, 'updated_at' => null],
            ['id' => 7, 'klinik_id' => 3, 'nama' => 'Biaya Administrasi', 'tarif' => 10000, 'kategori' => 'Administrasi', 'created_at' => null, 'updated_at' => null],
        ]);

        // obat (7 baris)
        DB::table('obat')->insert([
            ['id' => 1, 'klinik_id' => 3, 'nama' => 'Amoxicillin 500 mg', 'satuan' => 'kapsul', 'harga' => 1500, 'stok_minimum' => 20, 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'klinik_id' => 3, 'nama' => 'Paracetamol 500 mg', 'satuan' => 'tablet', 'harga' => 500, 'stok_minimum' => 50, 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'klinik_id' => 3, 'nama' => 'Cetirizine 10 mg', 'satuan' => 'tablet', 'harga' => 1000, 'stok_minimum' => 20, 'created_at' => null, 'updated_at' => null],
            ['id' => 4, 'klinik_id' => 3, 'nama' => 'Ibuprofen 400 mg', 'satuan' => 'tablet', 'harga' => 800, 'stok_minimum' => 30, 'created_at' => null, 'updated_at' => null],
            ['id' => 5, 'klinik_id' => 3, 'nama' => 'Omeprazole 20 mg', 'satuan' => 'kapsul', 'harga' => 2500, 'stok_minimum' => 20, 'created_at' => null, 'updated_at' => null],
            ['id' => 6, 'klinik_id' => 3, 'nama' => 'OBH Sirup 100 ml', 'satuan' => 'botol', 'harga' => 18000, 'stok_minimum' => 10, 'created_at' => null, 'updated_at' => null],
            ['id' => 7, 'klinik_id' => 3, 'nama' => 'Vitamin C 500 mg', 'satuan' => 'tablet', 'harga' => 600, 'stok_minimum' => 50, 'created_at' => null, 'updated_at' => null],
        ]);

        // stok_obat (8 baris)
        DB::table('stok_obat')->insert([
            ['id' => 1, 'obat_id' => 1, 'batch' => 'AMX-01', 'jumlah' => 120, 'kedaluwarsa' => '2027-06-30', 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'obat_id' => 2, 'batch' => 'PCT-01', 'jumlah' => 200, 'kedaluwarsa' => '2026-12-20', 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'obat_id' => 2, 'batch' => 'PCT-02', 'jumlah' => 150, 'kedaluwarsa' => '2027-08-31', 'created_at' => null, 'updated_at' => null],
            ['id' => 4, 'obat_id' => 3, 'batch' => 'CTZ-01', 'jumlah' => 4, 'kedaluwarsa' => '2027-03-31', 'created_at' => null, 'updated_at' => null],
            ['id' => 5, 'obat_id' => 4, 'batch' => 'IBU-01', 'jumlah' => 18, 'kedaluwarsa' => '2027-05-31', 'created_at' => null, 'updated_at' => null],
            ['id' => 6, 'obat_id' => 5, 'batch' => 'OMP-01', 'jumlah' => 60, 'kedaluwarsa' => '2027-09-30', 'created_at' => null, 'updated_at' => null],
            ['id' => 7, 'obat_id' => 6, 'batch' => 'OBH-01', 'jumlah' => 25, 'kedaluwarsa' => '2027-02-28', 'created_at' => null, 'updated_at' => null],
            ['id' => 8, 'obat_id' => 7, 'batch' => 'VTC-01', 'jumlah' => 290, 'kedaluwarsa' => '2027-10-31', 'created_at' => null, 'updated_at' => null],
        ]);

        // kunjungan (16 baris)
        DB::table('kunjungan')->insert([
            ['id' => 1, 'pasien_id' => 1, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-08 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'pasien_id' => 3, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-07 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'pasien_id' => 2, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-06 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 4, 'pasien_id' => 1, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-05 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 5, 'pasien_id' => 3, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-04 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 6, 'pasien_id' => 2, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-03 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 7, 'pasien_id' => 1, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-02 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 8, 'pasien_id' => 2, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-16 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 9, 'pasien_id' => 3, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-15 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 10, 'pasien_id' => 1, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-14 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 11, 'pasien_id' => 2, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-13 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 12, 'pasien_id' => 3, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-12 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 13, 'pasien_id' => 1, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-11 02:20:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Selesai', 'created_at' => null, 'updated_at' => null],
            ['id' => 14, 'pasien_id' => 1, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-17 01:30:00', 'nomor_antrean' => 1, 'jenis' => 'onsite', 'status' => 'Menunggu bayar', 'created_at' => null, 'updated_at' => null],
            ['id' => 15, 'pasien_id' => 3, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-17 02:00:00', 'nomor_antrean' => 2, 'jenis' => 'onsite', 'status' => 'Menunggu bayar', 'created_at' => null, 'updated_at' => null],
            ['id' => 16, 'pasien_id' => 2, 'tenaga_medis_id' => 1, 'waktu_kunjungan' => '2026-11-17 02:15:00', 'nomor_antrean' => 3, 'jenis' => 'online', 'status' => 'Menunggu bayar', 'created_at' => null, 'updated_at' => null],
        ]);

        // rekam_medis (16 baris)
        DB::table('rekam_medis')->insert([
            ['id' => 1, 'kunjungan_id' => 1, 'pasien_id' => 1, 'keluhan' => 'Demam, batuk', 'tanda_vital' => null, 'diagnosis' => 'Infeksi saluran napas', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'kunjungan_id' => 2, 'pasien_id' => 3, 'keluhan' => 'Bersin dan gatal', 'tanda_vital' => null, 'diagnosis' => 'Rinitis alergi', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'kunjungan_id' => 3, 'pasien_id' => 2, 'keluhan' => 'Nyeri gigi', 'tanda_vital' => null, 'diagnosis' => 'Infeksi gigi', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 4, 'kunjungan_id' => 4, 'pasien_id' => 1, 'keluhan' => 'Nyeri ulu hati', 'tanda_vital' => null, 'diagnosis' => 'Gastritis', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 5, 'kunjungan_id' => 5, 'pasien_id' => 3, 'keluhan' => 'Batuk berdahak', 'tanda_vital' => null, 'diagnosis' => 'Bronkitis ringan', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 6, 'kunjungan_id' => 6, 'pasien_id' => 2, 'keluhan' => 'Mudah lelah', 'tanda_vital' => null, 'diagnosis' => 'Hiperkolesterolemia', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 7, 'kunjungan_id' => 7, 'pasien_id' => 1, 'keluhan' => 'Demam', 'tanda_vital' => null, 'diagnosis' => 'Demam tidak spesifik', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 8, 'kunjungan_id' => 8, 'pasien_id' => 2, 'keluhan' => 'Demam', 'tanda_vital' => null, 'diagnosis' => 'Demam tidak spesifik', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 9, 'kunjungan_id' => 9, 'pasien_id' => 3, 'keluhan' => 'Nyeri tenggorokan', 'tanda_vital' => null, 'diagnosis' => 'Faringitis akut', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 10, 'kunjungan_id' => 10, 'pasien_id' => 1, 'keluhan' => 'Luka di kaki', 'tanda_vital' => null, 'diagnosis' => 'Vulnus excoriatum', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 11, 'kunjungan_id' => 11, 'pasien_id' => 2, 'keluhan' => 'Lemas', 'tanda_vital' => null, 'diagnosis' => 'Anemia ringan', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 12, 'kunjungan_id' => 12, 'pasien_id' => 3, 'keluhan' => 'Perih ulu hati', 'tanda_vital' => null, 'diagnosis' => 'Dispepsia', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 13, 'kunjungan_id' => 13, 'pasien_id' => 1, 'keluhan' => 'Bersin', 'tanda_vital' => null, 'diagnosis' => 'Rinitis alergi', 'tindakan' => null, 'created_at' => null, 'updated_at' => null],
            ['id' => 14, 'kunjungan_id' => 14, 'pasien_id' => 1, 'keluhan' => 'Demam dan batuk 2 hari', 'tanda_vital' => 'TD 120/80, suhu 37,8 C', 'diagnosis' => 'ISPA ringan', 'tindakan' => 'Istirahat cukup', 'created_at' => null, 'updated_at' => null],
            ['id' => 15, 'kunjungan_id' => 15, 'pasien_id' => 3, 'keluhan' => 'Bersin dan gatal', 'tanda_vital' => 'TD 110/70', 'diagnosis' => 'Rinitis alergi', 'tindakan' => 'Hindari pemicu', 'created_at' => null, 'updated_at' => null],
            ['id' => 16, 'kunjungan_id' => 16, 'pasien_id' => 2, 'keluhan' => 'Batuk pilek', 'tanda_vital' => 'suhu 100kwh', 'diagnosis' => 'cancer and capricorn', 'tindakan' => 'tidak ada, silahkan pakaikan gelang ungu.', 'created_at' => null, 'updated_at' => null],
        ]);

        // resep (15 baris)
        DB::table('resep')->insert([
            ['id' => 1, 'rekam_medis_id' => 1, 'diserahkan_pada' => '2026-11-08 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'rekam_medis_id' => 2, 'diserahkan_pada' => '2026-11-07 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'rekam_medis_id' => 3, 'diserahkan_pada' => '2026-11-06 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 4, 'rekam_medis_id' => 4, 'diserahkan_pada' => '2026-11-05 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 5, 'rekam_medis_id' => 5, 'diserahkan_pada' => '2026-11-04 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 6, 'rekam_medis_id' => 6, 'diserahkan_pada' => '2026-11-03 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 7, 'rekam_medis_id' => 7, 'diserahkan_pada' => '2026-11-02 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 8, 'rekam_medis_id' => 8, 'diserahkan_pada' => '2026-11-16 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 9, 'rekam_medis_id' => 9, 'diserahkan_pada' => '2026-11-15 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 10, 'rekam_medis_id' => 10, 'diserahkan_pada' => '2026-11-14 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 11, 'rekam_medis_id' => 11, 'diserahkan_pada' => '2026-11-13 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 12, 'rekam_medis_id' => 12, 'diserahkan_pada' => '2026-11-12 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 13, 'rekam_medis_id' => 13, 'diserahkan_pada' => '2026-11-11 02:35:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 14, 'rekam_medis_id' => 14, 'diserahkan_pada' => '2026-11-17 01:45:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 15, 'rekam_medis_id' => 15, 'diserahkan_pada' => '2026-11-17 15:34:41', 'created_at' => null, 'updated_at' => null],
        ]);

        // resep_obat (20 baris)
        DB::table('resep_obat')->insert([
            ['id' => 1, 'resep_id' => 1, 'obat_id' => 1, 'jumlah' => 15, 'aturan_pakai' => '3x1 dihabiskan'],
            ['id' => 2, 'resep_id' => 1, 'obat_id' => 2, 'jumlah' => 10, 'aturan_pakai' => '3x1 bila demam'],
            ['id' => 3, 'resep_id' => 2, 'obat_id' => 3, 'jumlah' => 7, 'aturan_pakai' => '1x1 malam'],
            ['id' => 4, 'resep_id' => 3, 'obat_id' => 1, 'jumlah' => 15, 'aturan_pakai' => '3x1 dihabiskan'],
            ['id' => 5, 'resep_id' => 3, 'obat_id' => 4, 'jumlah' => 6, 'aturan_pakai' => '2x1 bila nyeri'],
            ['id' => 6, 'resep_id' => 4, 'obat_id' => 5, 'jumlah' => 10, 'aturan_pakai' => '1x1 sebelum makan pagi'],
            ['id' => 7, 'resep_id' => 5, 'obat_id' => 6, 'jumlah' => 1, 'aturan_pakai' => '3x1 sendok makan'],
            ['id' => 8, 'resep_id' => 5, 'obat_id' => 2, 'jumlah' => 6, 'aturan_pakai' => '3x1 bila demam'],
            ['id' => 9, 'resep_id' => 6, 'obat_id' => 7, 'jumlah' => 10, 'aturan_pakai' => '1x1 pagi'],
            ['id' => 10, 'resep_id' => 7, 'obat_id' => 2, 'jumlah' => 10, 'aturan_pakai' => '3x1 sesudah makan'],
            ['id' => 11, 'resep_id' => 8, 'obat_id' => 2, 'jumlah' => 10, 'aturan_pakai' => '3x1 bila demam'],
            ['id' => 12, 'resep_id' => 9, 'obat_id' => 1, 'jumlah' => 15, 'aturan_pakai' => '3x1 dihabiskan'],
            ['id' => 13, 'resep_id' => 10, 'obat_id' => 4, 'jumlah' => 6, 'aturan_pakai' => '2x1 bila nyeri'],
            ['id' => 14, 'resep_id' => 11, 'obat_id' => 7, 'jumlah' => 10, 'aturan_pakai' => '1x1 pagi'],
            ['id' => 15, 'resep_id' => 11, 'obat_id' => 2, 'jumlah' => 6, 'aturan_pakai' => '3x1 bila demam'],
            ['id' => 16, 'resep_id' => 12, 'obat_id' => 5, 'jumlah' => 10, 'aturan_pakai' => '1x1 sebelum makan pagi'],
            ['id' => 17, 'resep_id' => 13, 'obat_id' => 3, 'jumlah' => 7, 'aturan_pakai' => '1x1 malam'],
            ['id' => 18, 'resep_id' => 14, 'obat_id' => 2, 'jumlah' => 10, 'aturan_pakai' => '3x1 bila demam'],
            ['id' => 19, 'resep_id' => 15, 'obat_id' => 3, 'jumlah' => 5, 'aturan_pakai' => '1x1 malam'],
            ['id' => 20, 'resep_id' => 15, 'obat_id' => 7, 'jumlah' => 10, 'aturan_pakai' => '1x1 pagi'],
        ]);

        // tagihan (16 baris)
        DB::table('tagihan')->insert([
            ['id' => 1, 'kunjungan_id' => 1, 'total' => 102500, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'kunjungan_id' => 2, 'total' => 82000, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'kunjungan_id' => 3, 'total' => 102300, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 4, 'kunjungan_id' => 4, 'total' => 135000, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 5, 'kunjungan_id' => 5, 'total' => 96000, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 6, 'kunjungan_id' => 6, 'total' => 126000, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 7, 'kunjungan_id' => 7, 'total' => 80000, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 8, 'kunjungan_id' => 8, 'total' => 80000, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 9, 'kunjungan_id' => 9, 'total' => 97500, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 10, 'kunjungan_id' => 10, 'total' => 139800, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 11, 'kunjungan_id' => 11, 'total' => 119000, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 12, 'kunjungan_id' => 12, 'total' => 100000, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 13, 'kunjungan_id' => 13, 'total' => 82000, 'status' => 'lunas', 'created_at' => null, 'updated_at' => null],
            ['id' => 14, 'kunjungan_id' => 14, 'total' => 80000, 'status' => 'belum bayar', 'created_at' => null, 'updated_at' => null],
            ['id' => 15, 'kunjungan_id' => 15, 'total' => 86000, 'status' => 'belum bayar', 'created_at' => null, 'updated_at' => null],
            ['id' => 16, 'kunjungan_id' => 16, 'total' => 460000, 'status' => 'belum bayar', 'created_at' => null, 'updated_at' => null],
        ]);

        // tagihan_layanan (26 baris)
        DB::table('tagihan_layanan')->insert([
            ['id' => 1, 'tagihan_id' => 1, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 2, 'tagihan_id' => 2, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 3, 'tagihan_id' => 3, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 4, 'tagihan_id' => 4, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 5, 'tagihan_id' => 4, 'layanan_id' => 5, 'jumlah' => 1, 'harga_satuan' => 35000],
            ['id' => 6, 'tagihan_id' => 5, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 7, 'tagihan_id' => 6, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 8, 'tagihan_id' => 6, 'layanan_id' => 6, 'jumlah' => 1, 'harga_satuan' => 45000],
            ['id' => 9, 'tagihan_id' => 7, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 10, 'tagihan_id' => 8, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 11, 'tagihan_id' => 9, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 12, 'tagihan_id' => 10, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 13, 'tagihan_id' => 10, 'layanan_id' => 3, 'jumlah' => 1, 'harga_satuan' => 60000],
            ['id' => 14, 'tagihan_id' => 11, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 15, 'tagihan_id' => 11, 'layanan_id' => 5, 'jumlah' => 1, 'harga_satuan' => 35000],
            ['id' => 16, 'tagihan_id' => 12, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 17, 'tagihan_id' => 13, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 18, 'tagihan_id' => 14, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 19, 'tagihan_id' => 15, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 20, 'tagihan_id' => 16, 'layanan_id' => 1, 'jumlah' => 1, 'harga_satuan' => 75000],
            ['id' => 21, 'tagihan_id' => 16, 'layanan_id' => 2, 'jumlah' => 1, 'harga_satuan' => 150000],
            ['id' => 22, 'tagihan_id' => 16, 'layanan_id' => 3, 'jumlah' => 1, 'harga_satuan' => 60000],
            ['id' => 23, 'tagihan_id' => 16, 'layanan_id' => 4, 'jumlah' => 1, 'harga_satuan' => 85000],
            ['id' => 24, 'tagihan_id' => 16, 'layanan_id' => 5, 'jumlah' => 1, 'harga_satuan' => 35000],
            ['id' => 25, 'tagihan_id' => 16, 'layanan_id' => 6, 'jumlah' => 1, 'harga_satuan' => 45000],
            ['id' => 26, 'tagihan_id' => 16, 'layanan_id' => 7, 'jumlah' => 1, 'harga_satuan' => 10000],
        ]);

        // tagihan_obat (20 baris)
        DB::table('tagihan_obat')->insert([
            ['id' => 1, 'tagihan_id' => 1, 'obat_id' => 1, 'jumlah' => 15, 'harga_satuan' => 1500],
            ['id' => 2, 'tagihan_id' => 1, 'obat_id' => 2, 'jumlah' => 10, 'harga_satuan' => 500],
            ['id' => 3, 'tagihan_id' => 2, 'obat_id' => 3, 'jumlah' => 7, 'harga_satuan' => 1000],
            ['id' => 4, 'tagihan_id' => 3, 'obat_id' => 1, 'jumlah' => 15, 'harga_satuan' => 1500],
            ['id' => 5, 'tagihan_id' => 3, 'obat_id' => 4, 'jumlah' => 6, 'harga_satuan' => 800],
            ['id' => 6, 'tagihan_id' => 4, 'obat_id' => 5, 'jumlah' => 10, 'harga_satuan' => 2500],
            ['id' => 7, 'tagihan_id' => 5, 'obat_id' => 6, 'jumlah' => 1, 'harga_satuan' => 18000],
            ['id' => 8, 'tagihan_id' => 5, 'obat_id' => 2, 'jumlah' => 6, 'harga_satuan' => 500],
            ['id' => 9, 'tagihan_id' => 6, 'obat_id' => 7, 'jumlah' => 10, 'harga_satuan' => 600],
            ['id' => 10, 'tagihan_id' => 7, 'obat_id' => 2, 'jumlah' => 10, 'harga_satuan' => 500],
            ['id' => 11, 'tagihan_id' => 8, 'obat_id' => 2, 'jumlah' => 10, 'harga_satuan' => 500],
            ['id' => 12, 'tagihan_id' => 9, 'obat_id' => 1, 'jumlah' => 15, 'harga_satuan' => 1500],
            ['id' => 13, 'tagihan_id' => 10, 'obat_id' => 4, 'jumlah' => 6, 'harga_satuan' => 800],
            ['id' => 14, 'tagihan_id' => 11, 'obat_id' => 7, 'jumlah' => 10, 'harga_satuan' => 600],
            ['id' => 15, 'tagihan_id' => 11, 'obat_id' => 2, 'jumlah' => 6, 'harga_satuan' => 500],
            ['id' => 16, 'tagihan_id' => 12, 'obat_id' => 5, 'jumlah' => 10, 'harga_satuan' => 2500],
            ['id' => 17, 'tagihan_id' => 13, 'obat_id' => 3, 'jumlah' => 7, 'harga_satuan' => 1000],
            ['id' => 18, 'tagihan_id' => 14, 'obat_id' => 2, 'jumlah' => 10, 'harga_satuan' => 500],
            ['id' => 19, 'tagihan_id' => 15, 'obat_id' => 3, 'jumlah' => 5, 'harga_satuan' => 1000],
            ['id' => 20, 'tagihan_id' => 15, 'obat_id' => 7, 'jumlah' => 10, 'harga_satuan' => 600],
        ]);

        // pembayaran (13 baris)
        DB::table('pembayaran')->insert([
            ['id' => 1, 'tagihan_id' => 1, 'jumlah' => 102500, 'metode' => 'Tunai', 'jumlah_diterima' => 102500, 'dibayar_pada' => '2026-11-08 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 2, 'tagihan_id' => 2, 'jumlah' => 82000, 'metode' => 'Tunai', 'jumlah_diterima' => 82000, 'dibayar_pada' => '2026-11-07 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 3, 'tagihan_id' => 3, 'jumlah' => 102300, 'metode' => 'Tunai', 'jumlah_diterima' => 102300, 'dibayar_pada' => '2026-11-06 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 4, 'tagihan_id' => 4, 'jumlah' => 135000, 'metode' => 'Tunai', 'jumlah_diterima' => 135000, 'dibayar_pada' => '2026-11-05 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 5, 'tagihan_id' => 5, 'jumlah' => 96000, 'metode' => 'Tunai', 'jumlah_diterima' => 96000, 'dibayar_pada' => '2026-11-04 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 6, 'tagihan_id' => 6, 'jumlah' => 126000, 'metode' => 'Tunai', 'jumlah_diterima' => 126000, 'dibayar_pada' => '2026-11-03 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 7, 'tagihan_id' => 7, 'jumlah' => 80000, 'metode' => 'Tunai', 'jumlah_diterima' => 80000, 'dibayar_pada' => '2026-11-02 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 8, 'tagihan_id' => 8, 'jumlah' => 80000, 'metode' => 'Tunai', 'jumlah_diterima' => 80000, 'dibayar_pada' => '2026-11-16 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 9, 'tagihan_id' => 9, 'jumlah' => 97500, 'metode' => 'Tunai', 'jumlah_diterima' => 97500, 'dibayar_pada' => '2026-11-15 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 10, 'tagihan_id' => 10, 'jumlah' => 139800, 'metode' => 'Tunai', 'jumlah_diterima' => 139800, 'dibayar_pada' => '2026-11-14 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 11, 'tagihan_id' => 11, 'jumlah' => 119000, 'metode' => 'Tunai', 'jumlah_diterima' => 119000, 'dibayar_pada' => '2026-11-13 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 12, 'tagihan_id' => 12, 'jumlah' => 100000, 'metode' => 'Tunai', 'jumlah_diterima' => 100000, 'dibayar_pada' => '2026-11-12 02:50:00', 'created_at' => null, 'updated_at' => null],
            ['id' => 13, 'tagihan_id' => 13, 'jumlah' => 82000, 'metode' => 'Tunai', 'jumlah_diterima' => 82000, 'dibayar_pada' => '2026-11-11 02:50:00', 'created_at' => null, 'updated_at' => null],
        ]);

        // audit_log (73 baris)
        DB::table('audit_log')->insert([
            ['id' => 1, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 1, 'keterangan' => null, 'waktu' => '2026-11-02 02:21:00'],
            ['id' => 2, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 1, 'keterangan' => 'Diagnosis: Demam tidak spesifik', 'waktu' => '2026-11-02 02:28:00'],
            ['id' => 3, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 7, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-02 02:35:00'],
            ['id' => 4, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 7, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-02 02:50:00'],
            ['id' => 5, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 2, 'keterangan' => null, 'waktu' => '2026-11-03 02:21:00'],
            ['id' => 6, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 2, 'keterangan' => 'Diagnosis: Hiperkolesterolemia', 'waktu' => '2026-11-03 02:28:00'],
            ['id' => 7, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 6, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-03 02:35:00'],
            ['id' => 8, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 6, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-03 02:50:00'],
            ['id' => 9, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 3, 'keterangan' => null, 'waktu' => '2026-11-04 02:21:00'],
            ['id' => 10, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 3, 'keterangan' => 'Diagnosis: Bronkitis ringan', 'waktu' => '2026-11-04 02:28:00'],
            ['id' => 11, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 5, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-04 02:35:00'],
            ['id' => 12, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 5, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-04 02:50:00'],
            ['id' => 13, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 1, 'keterangan' => null, 'waktu' => '2026-11-05 02:21:00'],
            ['id' => 14, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 1, 'keterangan' => 'Diagnosis: Gastritis', 'waktu' => '2026-11-05 02:28:00'],
            ['id' => 15, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 4, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-05 02:35:00'],
            ['id' => 16, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 4, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-05 02:50:00'],
            ['id' => 17, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 2, 'keterangan' => null, 'waktu' => '2026-11-06 02:21:00'],
            ['id' => 18, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 2, 'keterangan' => 'Diagnosis: Infeksi gigi', 'waktu' => '2026-11-06 02:28:00'],
            ['id' => 19, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 3, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-06 02:35:00'],
            ['id' => 20, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 3, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-06 02:50:00'],
            ['id' => 21, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 3, 'keterangan' => null, 'waktu' => '2026-11-07 02:21:00'],
            ['id' => 22, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 3, 'keterangan' => 'Diagnosis: Rinitis alergi', 'waktu' => '2026-11-07 02:28:00'],
            ['id' => 23, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 2, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-07 02:35:00'],
            ['id' => 24, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 2, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-07 02:50:00'],
            ['id' => 25, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 1, 'keterangan' => null, 'waktu' => '2026-11-08 02:21:00'],
            ['id' => 26, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 1, 'keterangan' => 'Diagnosis: Infeksi saluran napas', 'waktu' => '2026-11-08 02:28:00'],
            ['id' => 27, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 1, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-08 02:35:00'],
            ['id' => 28, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 1, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-08 02:50:00'],
            ['id' => 29, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 1, 'keterangan' => null, 'waktu' => '2026-11-11 02:21:00'],
            ['id' => 30, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 1, 'keterangan' => 'Diagnosis: Rinitis alergi', 'waktu' => '2026-11-11 02:28:00'],
            ['id' => 31, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 13, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-11 02:35:00'],
            ['id' => 32, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 13, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-11 02:50:00'],
            ['id' => 33, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 3, 'keterangan' => null, 'waktu' => '2026-11-12 02:21:00'],
            ['id' => 34, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 3, 'keterangan' => 'Diagnosis: Dispepsia', 'waktu' => '2026-11-12 02:28:00'],
            ['id' => 35, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 12, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-12 02:35:00'],
            ['id' => 36, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 12, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-12 02:50:00'],
            ['id' => 37, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 2, 'keterangan' => null, 'waktu' => '2026-11-13 02:21:00'],
            ['id' => 38, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 2, 'keterangan' => 'Diagnosis: Anemia ringan', 'waktu' => '2026-11-13 02:28:00'],
            ['id' => 39, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 11, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-13 02:35:00'],
            ['id' => 40, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 11, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-13 02:50:00'],
            ['id' => 41, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 1, 'keterangan' => null, 'waktu' => '2026-11-14 02:21:00'],
            ['id' => 42, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 1, 'keterangan' => 'Diagnosis: Vulnus excoriatum', 'waktu' => '2026-11-14 02:28:00'],
            ['id' => 43, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 10, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-14 02:35:00'],
            ['id' => 44, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 10, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-14 02:50:00'],
            ['id' => 45, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 3, 'keterangan' => null, 'waktu' => '2026-11-15 02:21:00'],
            ['id' => 46, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 3, 'keterangan' => 'Diagnosis: Faringitis akut', 'waktu' => '2026-11-15 02:28:00'],
            ['id' => 47, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 9, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-15 02:35:00'],
            ['id' => 48, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 9, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-15 02:50:00'],
            ['id' => 49, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 2, 'keterangan' => null, 'waktu' => '2026-11-16 02:21:00'],
            ['id' => 50, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 2, 'keterangan' => 'Diagnosis: Demam tidak spesifik', 'waktu' => '2026-11-16 02:28:00'],
            ['id' => 51, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 8, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-16 02:35:00'],
            ['id' => 52, 'akun_pengguna_id' => 5, 'aksi' => 'bayar', 'entitas' => 'pembayaran', 'entitas_id' => 8, 'keterangan' => 'Diturunkan dari data lama (pembayaran kasir)', 'waktu' => '2026-11-16 02:50:00'],
            ['id' => 53, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 1, 'keterangan' => 'Diagnosis: ISPA ringan', 'waktu' => '2026-11-17 01:35:00'],
            ['id' => 54, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 14, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-17 01:45:00'],
            ['id' => 55, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 3, 'keterangan' => 'Diagnosis: Rinitis alergi', 'waktu' => '2026-11-17 02:05:00'],
            ['id' => 56, 'akun_pengguna_id' => 7, 'aksi' => 'login', 'entitas' => 'akun', 'entitas_id' => 7, 'keterangan' => null, 'waktu' => '2026-11-17 15:33:55'],
            ['id' => 57, 'akun_pengguna_id' => 7, 'aksi' => 'logout', 'entitas' => 'akun', 'entitas_id' => 7, 'keterangan' => null, 'waktu' => '2026-11-17 15:34:24'],
            ['id' => 58, 'akun_pengguna_id' => 4, 'aksi' => 'login', 'entitas' => 'akun', 'entitas_id' => 4, 'keterangan' => null, 'waktu' => '2026-11-17 15:34:39'],
            ['id' => 59, 'akun_pengguna_id' => 4, 'aksi' => 'ubah', 'entitas' => 'stok', 'entitas_id' => 15, 'keterangan' => null, 'waktu' => '2026-11-17 15:34:41'],
            ['id' => 60, 'akun_pengguna_id' => 4, 'aksi' => 'serah', 'entitas' => 'resep', 'entitas_id' => 15, 'keterangan' => 'Diturunkan dari data lama (penyerahan resep)', 'waktu' => '2026-11-17 15:34:41'],
            ['id' => 61, 'akun_pengguna_id' => 4, 'aksi' => 'logout', 'entitas' => 'akun', 'entitas_id' => 4, 'keterangan' => null, 'waktu' => '2026-11-17 15:35:09'],
            ['id' => 62, 'akun_pengguna_id' => 2, 'aksi' => 'login', 'entitas' => 'akun', 'entitas_id' => 2, 'keterangan' => null, 'waktu' => '2026-11-17 15:35:41'],
            ['id' => 63, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'rekam medis', 'entitas_id' => 2, 'keterangan' => null, 'waktu' => '2026-11-17 15:35:47'],
            ['id' => 64, 'akun_pengguna_id' => 2, 'aksi' => 'lihat', 'entitas' => 'riwayat rekam medis', 'entitas_id' => 2, 'keterangan' => '4 catatan', 'waktu' => '2026-11-17 15:35:47'],
            ['id' => 65, 'akun_pengguna_id' => 2, 'aksi' => 'ubah', 'entitas' => 'rekam_medis', 'entitas_id' => 16, 'keterangan' => null, 'waktu' => '2026-11-17 15:39:24'],
            ['id' => 66, 'akun_pengguna_id' => 2, 'aksi' => 'buat', 'entitas' => 'rekam medis', 'entitas_id' => 2, 'keterangan' => 'Diagnosis: cancer and capricorn', 'waktu' => '2026-11-17 15:39:24'],
            ['id' => 67, 'akun_pengguna_id' => 2, 'aksi' => 'logout', 'entitas' => 'akun', 'entitas_id' => 2, 'keterangan' => null, 'waktu' => '2026-11-17 15:39:40'],
            ['id' => 68, 'akun_pengguna_id' => 4, 'aksi' => 'login', 'entitas' => 'akun', 'entitas_id' => 4, 'keterangan' => null, 'waktu' => '2026-11-17 15:39:54'],
            ['id' => 69, 'akun_pengguna_id' => 4, 'aksi' => 'logout', 'entitas' => 'akun', 'entitas_id' => 4, 'keterangan' => null, 'waktu' => '2026-11-17 15:40:11'],
            ['id' => 70, 'akun_pengguna_id' => 2, 'aksi' => 'login', 'entitas' => 'akun', 'entitas_id' => 2, 'keterangan' => null, 'waktu' => '2026-11-17 15:40:23'],
            ['id' => 71, 'akun_pengguna_id' => 2, 'aksi' => 'logout', 'entitas' => 'akun', 'entitas_id' => 2, 'keterangan' => null, 'waktu' => '2026-11-17 15:40:33'],
            ['id' => 72, 'akun_pengguna_id' => 6, 'aksi' => 'login', 'entitas' => 'akun', 'entitas_id' => 6, 'keterangan' => null, 'waktu' => '2026-11-17 15:40:44'],
            ['id' => 73, 'akun_pengguna_id' => 6, 'aksi' => 'logout', 'entitas' => 'akun', 'entitas_id' => 6, 'keterangan' => null, 'waktu' => '2026-11-17 15:42:03'],
        ]);
        });
    }
}
