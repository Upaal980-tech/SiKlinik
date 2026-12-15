#!/usr/bin/env python3
# =====================================================================
# SiKlinik · 11_anonimisasi.py
# Mengubah register pasien/kunjungan lama (data pribadi asli, .xlsx atau .csv) menjadi
# berkas anonim yang aman dimasukkan ke staging/repo/server uji.
#
# Pakai  : ANON_SALT='<rahasia-panjang>' python3 11_anonimisasi.py asli.xlsx anonim.xlsx
#          (keluaran .xlsx otomatis disertai anonim.csv, itu yang dimuat dengan \copy)
#          Membaca/menulis .xlsx butuh:  pip install openpyxl   (.csv tidak butuh apa-apa)
# Aturan : - JALANKAN DI LAPTOP PEMEGANG DATA ASLI. File asli tidak boleh masuk repo,
#            chat, atau server. Salt disimpan di luar repo dan TIDAK ditulis di mana pun.
#          - Deterministik: nilai asli yang sama selalu menjadi nilai anonim yang sama
#            (HMAC-SHA256 + salt), jadi pasien yang sama tetap satu pasien saat migrasi.
#          - Satu arah: tidak ada berkas pemetaan asli -> anonim yang dihasilkan.
#          - NIK anonim TETAP lolos aturan basis data SiKlinik (digit 7-12 = tgl lahir
#            hasil generalisasi + 40 untuk perempuan). NIK yang aslinya sudah tidak cocok
#            tetap dibuat tidak cocok, agar masalah kualitas data ikut teruji.
#          - Tanggal lahir yang tidak terbaca/mustahil (mis. 31/02/1985) menjadi 00/00/0000: tetap
#            ditolak saat migrasi dan tahunnya tidak bocor.
#          - Masalah kualitas data lain (tanggal salah format, kolom kosong, dokter/layanan
#            tak dikenal, dsb.) SENGAJA dipertahankan agar uji migrasi mewakili data sebenarnya.
# =====================================================================
import csv, hmac, hashlib, os, re, sys
from datetime import date

KOLOM = ["no_lama", "no_rm_lama", "nama", "nik", "jenis_kelamin", "tgl_lahir", "alamat", "no_telepon",
         "no_bpjs", "tgl_kunjungan", "dokter", "penjamin", "keluhan", "diagnosis", "tindakan", "layanan",
         "qty", "harga_satuan", "status_bayar", "tgl_bayar", "jumlah_bayar", "metode_bayar"]

NAMA_L = ["Bayu", "Dimas", "Galih", "Heru", "Irfan", "Krisna", "Lukman", "Mahendra", "Naufal", "Pandu", "Rangga", "Satria",
          "Teddy", "Wahyu", "Yoga", "Zainal", "Arif", "Fikri", "Gunawan", "Rizal"]
NAMA_P = ["Ayu", "Bella", "Citra", "Dinda", "Elisa", "Farah", "Gina", "Hesti", "Ika", "Jasmine", "Kartika", "Laras",
          "Mira", "Nia", "Olivia", "Putri", "Rina", "Salsa", "Tari", "Wulan"]
MARGA = ["Prakoso", "Safitri", "Wibowo", "Maharani", "Setiadi", "Kusumawati", "Hermawan", "Puspitasari", "Santoso", "Ramadani",
         "Gunadi", "Anindita", "Saputro", "Fitriani", "Nasution", "Oktaviani", "Siregar", "Purnama", "Wardhana", "Amalia"]


def kunci() -> bytes:
    salt = os.environ.get("ANON_SALT", "")
    if len(salt) < 16:
        sys.exit("ANON_SALT wajib diisi (minimal 16 karakter) dan jangan disimpan di repo.")
    return salt.encode()


def h(nilai: str, ruang: str) -> int:
    d = hmac.new(kunci(), f"{ruang}|{nilai}".encode(), hashlib.sha256).digest()
    return int.from_bytes(d, "big")


def digit_samar(asli: str, ruang: str, simpan_awal: int = 0) -> str:
    """Ganti digit dengan digit semu dengan panjang sama; simpan_awal digit pertama dipertahankan."""
    d = re.sub(r"\D", "", asli)
    if not d:
        return asli.strip()
    n = len(d) - simpan_awal
    acak = str(h(d, ruang)).zfill(n)[-n:] if n > 0 else ""
    return d[:simpan_awal] + acak


def tgl(asli: str):
    """Baca dd/mm/yyyy, dd-mm-yyyy, yyyy-mm-dd -> date; selain itu None."""
    s = (asli or "").strip()
    try:
        m = re.fullmatch(r"(\d{4})-(\d{1,2})-(\d{1,2})", s)
        if m:
            return date(int(m[1]), int(m[2]), int(m[3]))
        m = re.fullmatch(r"(\d{1,2})[/-](\d{1,2})[/-](\d{4})", s)
        if m:
            return date(int(m[3]), int(m[2]), int(m[1]))
    except ValueError:
        pass
    return None


def perempuan(jk: str) -> bool:
    return (jk or "").strip().lower() in ("p", "pr", "perempuan", "wanita")


def jk_efektif(b: dict) -> str:
    """'P'/'L' dari kolom jenis_kelamin; bila tak terbaca, dari digit hari pada NIK (>40 = perempuan); selain itu ''."""
    jk = (b.get("jenis_kelamin", "") or "").strip().lower()
    if jk in ("p", "pr", "perempuan", "wanita"):
        return "P"
    if jk in ("l", "lk", "laki-laki", "laki", "pria"):
        return "L"
    nik = re.sub(r"\s", "", b.get("nik", ""))
    return ("P" if int(nik[6:8]) > 40 else "L") if re.fullmatch(r"\d{16}", nik) else ""


def samar_nama(b: dict, terpakai: dict) -> str:
    """Nama samaran sesuai jenis kelamin; deterministik per nama asli; dua orang berbeda tidak mendapat nama sama."""
    asli = (b.get("nama", "") or "").strip()
    if not asli:
        return ""
    depan = NAMA_P if jk_efektif(b) == "P" else NAMA_L
    for percobaan in range(200):
        x = h(f"{asli.lower()}#{percobaan}", "nama")
        hasil = f"{depan[x % len(depan)]} {MARGA[(x // 100) % len(MARGA)]}"
        if terpakai.setdefault(hasil, asli.lower()) == asli.lower():
            return hasil
    sys.exit("Gagal membuat nama anonim unik; ganti ANON_SALT.")


def samar_tgl_lahir(asli: str) -> str:
    """Generalisasi: hanya tahun lahir yang dipertahankan (-> 1 Januari tahun itu)."""
    if not (asli or "").strip():
        return ""
    if tgl(asli) is None:                                        # tanggal mustahil/rusak: tetap rusak, tanpa membocorkan tahun
        return "00/00/0000"
    m = re.search(r"(19|20)\d{2}", asli)
    return f"{m.group(0)}-01-01" if m else "00/00/0000"


def nik_konsisten(nik: str, lahir, jk: str) -> bool:
    if not (re.fullmatch(r"\d{16}", nik) and lahir):
        return False
    hari = lahir.day + (40 if jk in ("P", "perempuan") or perempuan(jk) else 0)
    return nik[6:8] == f"{hari:02d}" and nik[8:10] == f"{lahir.month:02d}" and nik[10:12] == f"{lahir.year % 100:02d}"


def samar_nik(b: dict, terpakai: dict) -> str:
    asli = re.sub(r"\s", "", b.get("nik", ""))
    if not asli:
        return ""
    if not re.fullmatch(r"\d{16}", asli):                       # NIK kotor: samarkan, panjang dipertahankan
        return digit_samar(asli, "nik", simpan_awal=min(6, len(re.sub(r"\D", "", asli))))
    lahir_asli = tgl(b.get("tgl_lahir", ""))
    jk = jk_efektif(b)
    cocok = nik_konsisten(asli, lahir_asli, jk)
    thn = samar_tgl_lahir(b.get("tgl_lahir", ""))
    for percobaan in range(50):                                  # hindari dua orang berbeda -> NIK sama
        urut = f"{h(asli + '#' + str(percobaan), 'nik') % 10000:04d}"
        if thn and cocok:
            hari = 1 + (40 if jk == "P" else 0)
            tengah = f"{hari:02d}01{int(thn[:4]) % 100:02d}"
        else:                                                    # sengaja tidak cocok / tak bisa diturunkan
            tengah = f"{h(asli + '#' + str(percobaan), 'tengah') % 10**6:06d}"
            if thn and nik_konsisten(asli[:6] + tengah + urut, tgl(thn), jk):
                tengah = f"{(int(tengah) + 1) % 10**6:06d}"
        hasil = asli[:6] + tengah + urut
        if terpakai.setdefault(hasil, asli) == asli:
            return hasil
    sys.exit("Gagal membuat NIK anonim unik; ganti ANON_SALT.")


def samar_hp(asli: str) -> str:
    """Format seluler dipertahankan (08.. atau 628.. / +628..), sisa digit disamarkan, panjang tetap."""
    d = re.sub(r"\D", "", asli)
    if not d:
        return asli.strip()
    awal = "628" if d.startswith("628") else ("08" if d.startswith("08") else d[:1])
    return ("+" if asli.strip().startswith("+") else "") + awal + digit_samar(d[len(awal):], "hp", 0)


def samar_rm(asli: str) -> str:
    a = asli.strip()
    return f"RM{h(a, 'rm') % 10**6:06d}" if a else ""


def bersih_teks(teks: str, nama_asli: str) -> str:
    """Teks bebas (keluhan/tindakan): buang nama pasien sendiri, deretan >=6 digit, dan email."""
    t = teks or ""
    for kata in {nama_asli.strip(), *[k for k in re.split(r"\s+", nama_asli) if len(k) >= 4]}:
        if kata:
            t = re.sub(re.escape(kata), "[nama]", t, flags=re.I)
    t = re.sub(r"[\w.+-]+@[\w-]+\.[\w.]+", "[email]", t)
    return re.sub(r"\d{6,}", "[angka]", t)


def baca(path: str):
    if path.lower().endswith(".xlsx"):
        from openpyxl import load_workbook
        ws = load_workbook(path, read_only=True, data_only=True).worksheets[0]
        baris = [["" if c is None else str(c) for c in r] for r in ws.iter_rows(values_only=True)]
        kepala, isi = baris[0], baris[1:]
        return kepala, [dict(zip(kepala, r)) for r in isi if any(x.strip() for x in r)]
    with open(path, newline="", encoding="utf-8-sig") as f:
        r = csv.DictReader(f)
        return r.fieldnames, list(r)


def tulis(path: str, kepala, baris):
    csv_path = re.sub(r"\.xlsx$", ".csv", path, flags=re.I)
    with open(csv_path, "w", newline="", encoding="utf-8") as g:
        w = csv.DictWriter(g, fieldnames=kepala)
        w.writeheader()
        w.writerows(baris)
    if path.lower().endswith(".xlsx"):
        from openpyxl import Workbook
        wb = Workbook()
        ws = wb.active
        ws.title = "register_lama"
        ws.append(kepala)
        for b in baris:
            ws.append([b.get(k, "") for k in kepala])
        for kol in ws.columns:
            ws.column_dimensions[kol[0].column_letter].width = min(40, max(10, max(len(str(c.value or "")) for c in kol) + 2))
        ws.freeze_panes = "A2"
        wb.save(path)
    return csv_path


def main():
    if len(sys.argv) != 3:
        sys.exit("Pakai: ANON_SALT=... python3 11_anonimisasi.py asli.(xlsx|csv) anonim.(xlsx|csv)")
    src, dst = sys.argv[1], sys.argv[2]
    kunci()                                                      # gagal cepat bila salt kosong
    kepala, data = baca(src)
    kurang = [k for k in KOLOM if k not in kepala]
    if kurang:
        sys.exit(f"Kolom wajib tidak ada di {src}: {', '.join(kurang)}")
    terpakai, nama_terpakai, hasil = {}, {}, []
    for b in data:
        asli = dict(b)
        b["nama"] = samar_nama(asli, nama_terpakai)
        b["nik"] = samar_nik(asli, terpakai)
        b["no_rm_lama"] = samar_rm(asli.get("no_rm_lama", ""))
        b["tgl_lahir"] = samar_tgl_lahir(asli.get("tgl_lahir", ""))
        b["alamat"] = "Alamat dianonimkan" if asli.get("alamat", "").strip() else ""
        b["no_telepon"] = samar_hp(asli.get("no_telepon", ""))
        b["no_bpjs"] = digit_samar(asli.get("no_bpjs", ""), "bpjs")
        for kolom in ("keluhan", "tindakan"):
            b[kolom] = bersih_teks(asli.get(kolom, ""), asli.get("nama", ""))
        hasil.append(b)
    csv_path = tulis(dst, kepala, hasil)
    print(f"Anonimisasi selesai: {len(hasil)} baris -> {dst}" + (f" dan {csv_path}" if csv_path != dst else ""))
    print("Dianonimkan  : nama, no_rm_lama, nik (6 digit wilayah tetap, tgl lahir digeneralisasi), tgl_lahir (hanya tahun),")
    print("               alamat, no_telepon, no_bpjs, nama/angka/email di keluhan & tindakan")
    print("Dipertahankan: dokter, penjamin, diagnosis, layanan, qty, harga, tanggal kunjungan/bayar, status, metode")
    print(f"Dibuat       : {date.today().isoformat()}  (salt tidak dicatat)")


if __name__ == "__main__":
    main()
