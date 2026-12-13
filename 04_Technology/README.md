# 04 - Technology Architecture (Arsitektur Teknologi)

**Disusun oleh:** Gerald Andrew Senjaya (Network / DevOps)  
**Direview oleh:** Naufal Ulul Albab (Programmer)

## Deskripsi Folder
Folder ini memuat seluruh artefak keputusan teknologi, topologi jaringan, dan perencanaan infrastruktur untuk aplikasi SiKlinik (MVP). Fokus utama dari folder ini adalah memastikan aplikasi dapat berjalan dengan andal, aman, dan sesuai dengan batasan biaya (TCO) dengan menggunakan *framework* PHP (Laravel) yang di-*hosting* secara terpusat di Cloud.

## Daftar Artefak
1. **`topologi-to-be.png` / `.drawio`**
   Diagram alur jaringan target (Client LAN -> HTTPS -> Cloud Firewall -> Railway Web Server -> MySQL Database) dengan pendekatan isolasi *Private Network*.
2. **`deployment-diagram.png` / `.drawio`**
   Rancangan penempatan komponen (Aplikasi Laravel, Nginx, dan MySQL) di dalam *environment Cloud* (Railway).
3. **`security-plan.md`**
   Rencana keamanan sistem, mencakup protokol HTTPS/SSL otomatis, penerapan *Environment Variables* (`.env`), isolasi *Private Network* untuk Database, dan strategi *Automated Backup* menggunakan GitHub Actions.
4. **`tco-analysis.md`**
   Analisis Total Cost of Ownership (TCO) untuk 12 bulan ke depan, berfokus pada penggunaan Railway (sebagai *All-in-One PaaS*) sebagai opsi paling efisien dibandingkan VPS manual.

## Catatan Teknis
- **Stack Teknologi:** PHP 8.4.28, Laravel Framework, MySQL.
- **Hosting Target (P14):** Railway (PaaS) dengan domain `*.up.railway.app`.
- **Strategi Rilis:** Kami menerapkan CI/CD (Continuous Integration / Continuous Deployment) dengan menghubungkan repositori GitHub langsung ke Railway. Setiap perubahan pada branch `main` akan otomatis memicu proses *build* dan *deploy*.
