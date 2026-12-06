<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Skema relasional SiKlinik, mengikuti ERD Konseptual Klinik.
 * 16 entitas pada ERD + 4 tabel penghubung untuk relasi banyak-ke-banyak
 * (resep_obat, resep_stok, tagihan_layanan, tagihan_obat).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('paket_langganan', function (Blueprint $table) {
            $table->id();
            $table->string('nama', 50)->unique();
            $table->unsignedInteger('harga');
            $table->unsignedSmallInteger('maks_pengguna');
            $table->json('fitur');
            $table->timestamps();
        });

        Schema::create('klinik', function (Blueprint $table) {
            $table->id();
            $table->foreignId('paket_langganan_id')->nullable()->constrained('paket_langganan')->restrictOnDelete();
            $table->string('kode', 50)->unique();
            $table->string('nama', 120);
            $table->date('berlaku_sampai')->nullable();
            $table->boolean('aktif')->default(true);
            $table->timestamps();
        });

        Schema::create('tagihan_langganan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('klinik_id')->constrained('klinik')->restrictOnDelete();
            $table->unsignedInteger('jumlah');
            $table->date('jatuh_tempo');
            $table->boolean('lunas')->default(false);
            $table->timestamps();
        });

        Schema::create('akun_pengguna', function (Blueprint $table) {
            $table->id();
            $table->foreignId('klinik_id')->nullable()->constrained('klinik')->restrictOnDelete();
            $table->string('username', 50);
            $table->string('nama', 120);
            $table->string('peran', 30);
            $table->string('email', 120)->nullable();
            $table->boolean('mfa_aktif')->default(true);
            $table->string('kata_sandi', 255);
            $table->boolean('aktif')->default(true);
            $table->timestamps();
            $table->unique(['klinik_id', 'username']);
        });

        Schema::create('tenaga_medis', function (Blueprint $table) {
            $table->id();
            $table->foreignId('klinik_id')->constrained('klinik')->restrictOnDelete();
            $table->foreignId('akun_pengguna_id')->constrained('akun_pengguna')->restrictOnDelete()->unique();
            $table->string('jenis', 20);
            $table->timestamps();
        });

        Schema::create('jadwal_dokter', function (Blueprint $table) {
            $table->id();
            $table->foreignId('tenaga_medis_id')->constrained('tenaga_medis')->cascadeOnDelete();
            $table->unsignedTinyInteger('hari');
            $table->time('jam_mulai');
            $table->time('jam_selesai');
            $table->string('poli', 60);
            $table->timestamps();
        });

        Schema::create('pasien', function (Blueprint $table) {
            $table->id();
            $table->foreignId('klinik_id')->constrained('klinik')->restrictOnDelete();
            $table->string('no_rm', 20);
            $table->string('nik', 16);
            $table->string('nama', 120);
            $table->date('tanggal_lahir');
            $table->char('jenis_kelamin', 1);
            $table->string('alamat', 255)->nullable();
            $table->string('telepon', 20)->nullable();
            $table->timestamps();
            $table->unique(['klinik_id', 'no_rm']);
            $table->unique(['klinik_id', 'nik']);
        });

        Schema::create('layanan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('klinik_id')->constrained('klinik')->restrictOnDelete();
            $table->string('nama', 120);
            $table->unsignedInteger('tarif');
            $table->string('kategori', 40);
            $table->timestamps();
        });

        Schema::create('obat', function (Blueprint $table) {
            $table->id();
            $table->foreignId('klinik_id')->constrained('klinik')->restrictOnDelete();
            $table->string('nama', 120);
            $table->string('satuan', 20);
            $table->unsignedInteger('harga');
            $table->unsignedInteger('stok_minimum')->default(0);
            $table->timestamps();
        });

        Schema::create('stok_obat', function (Blueprint $table) {
            $table->id();
            $table->foreignId('obat_id')->constrained('obat')->restrictOnDelete();
            $table->string('batch', 30);
            $table->unsignedInteger('jumlah');
            $table->date('kedaluwarsa');
            $table->timestamps();
            $table->unique(['obat_id', 'batch']);
        });

        Schema::create('kunjungan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pasien_id')->constrained('pasien')->restrictOnDelete();
            $table->foreignId('tenaga_medis_id')->constrained('tenaga_medis')->restrictOnDelete();
            $table->dateTime('waktu_kunjungan');
            $table->unsignedSmallInteger('nomor_antrean');
            $table->string('jenis', 10);
            $table->string('status', 30);
            $table->timestamps();
        });

        Schema::create('rekam_medis', function (Blueprint $table) {
            $table->id();
            $table->foreignId('kunjungan_id')->constrained('kunjungan')->restrictOnDelete()->unique();
            $table->foreignId('pasien_id')->constrained('pasien')->restrictOnDelete();
            $table->text('keluhan')->nullable();
            $table->text('tanda_vital')->nullable();
            $table->text('diagnosis')->nullable();
            $table->text('tindakan')->nullable();
            $table->timestamps();
        });

        Schema::create('resep', function (Blueprint $table) {
            $table->id();
            $table->foreignId('rekam_medis_id')->constrained('rekam_medis')->restrictOnDelete();
            $table->dateTime('diserahkan_pada')->nullable();
            $table->timestamps();
        });

        Schema::create('resep_obat', function (Blueprint $table) {
            $table->id();
            $table->foreignId('resep_id')->constrained('resep')->cascadeOnDelete();
            $table->foreignId('obat_id')->constrained('obat')->restrictOnDelete();
            $table->unsignedInteger('jumlah');
            $table->string('aturan_pakai', 120)->nullable();
            $table->unique(['resep_id', 'obat_id']);
        });

        Schema::create('resep_stok', function (Blueprint $table) {
            $table->id();
            $table->foreignId('resep_id')->constrained('resep')->cascadeOnDelete();
            $table->foreignId('stok_obat_id')->constrained('stok_obat')->restrictOnDelete();
            $table->unsignedInteger('jumlah');
        });

        Schema::create('tagihan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('kunjungan_id')->constrained('kunjungan')->restrictOnDelete()->unique();
            $table->unsignedInteger('total');
            $table->string('status', 20);
            $table->timestamps();
        });

        Schema::create('tagihan_layanan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('tagihan_id')->constrained('tagihan')->cascadeOnDelete();
            $table->foreignId('layanan_id')->constrained('layanan')->restrictOnDelete();
            $table->unsignedSmallInteger('jumlah')->default(1);
            $table->unsignedInteger('harga_satuan');
        });

        Schema::create('tagihan_obat', function (Blueprint $table) {
            $table->id();
            $table->foreignId('tagihan_id')->constrained('tagihan')->cascadeOnDelete();
            $table->foreignId('obat_id')->constrained('obat')->restrictOnDelete();
            $table->unsignedInteger('jumlah');
            $table->unsignedInteger('harga_satuan');
        });

        Schema::create('pembayaran', function (Blueprint $table) {
            $table->id();
            $table->foreignId('tagihan_id')->constrained('tagihan')->restrictOnDelete();
            $table->unsignedInteger('jumlah');
            $table->string('metode', 20);
            $table->unsignedInteger('jumlah_diterima')->nullable();
            $table->dateTime('dibayar_pada');
            $table->timestamps();
        });

        Schema::create('audit_log', function (Blueprint $table) {
            $table->id();
            $table->foreignId('akun_pengguna_id')->nullable()->constrained('akun_pengguna')->nullOnDelete();
            $table->string('aksi', 40);
            $table->string('entitas', 40);
            $table->unsignedBigInteger('entitas_id')->nullable();
            $table->string('keterangan', 255)->nullable();
            $table->dateTime('waktu');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('audit_log');
        Schema::dropIfExists('pembayaran');
        Schema::dropIfExists('tagihan_obat');
        Schema::dropIfExists('tagihan_layanan');
        Schema::dropIfExists('tagihan');
        Schema::dropIfExists('resep_stok');
        Schema::dropIfExists('resep_obat');
        Schema::dropIfExists('resep');
        Schema::dropIfExists('rekam_medis');
        Schema::dropIfExists('kunjungan');
        Schema::dropIfExists('stok_obat');
        Schema::dropIfExists('obat');
        Schema::dropIfExists('layanan');
        Schema::dropIfExists('pasien');
        Schema::dropIfExists('jadwal_dokter');
        Schema::dropIfExists('tenaga_medis');
        Schema::dropIfExists('akun_pengguna');
        Schema::dropIfExists('tagihan_langganan');
        Schema::dropIfExists('klinik');
        Schema::dropIfExists('paket_langganan');
    }
};
