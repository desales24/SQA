# Daftar Pekerjaan (Task List) — Fransiskus Desalaes Bayu Priatmoko

**Sumber Acuan:** [Turnitin - Kelompok 9.pdf](file:///home/desales/sqa/uas/Turnitin%20-%20Kelompok%209.pdf) (Dokumen Perencanaan Kualitas / *Software Quality Assurance Plan* v1.0 - Sprint 1)  
**Proyek:** Boundary & Parameter Testing pada API Informasi Negara Menggunakan Postman (`REST Countries API v5` — `https://api.restcountries.com`)  
**Identitas & Peran:**
* **Nama (di dokumen):** Fransiskus Desalaes Bayu Priatmoko (`20230801109`)
* **Peran:** API Tester & Bug Reporter — Auth, Rate Limit & Quota

---

## 1. Prasyarat Sebelum Mulai (*Entry Criteria*)
Pastikan hal-hal berikut sudah siap (termasuk ketergantungan dari Fase 0 milik QA Lead Aqla Harun Ramadhani Johananda):
- [ ] Situs `https://api.restcountries.com` dapat diakses secara online.
- [ ] Dokumentasi resmi REST Countries API v5 tersedia sebagai pembanding perilaku API.
- [ ] Postman v11+ (`pm.test`) dan Newman CLI siap digunakan.
- [ ] Fase 0 (*Reconnaissance & Smoke Test*) selesai (`200 OK`): Postman Collection & Environment sudah diinisialisasi, API key Free tier aktif terkonfigurasi di Environment (tipe `secret`), skema `data.objects` & `data.meta` terverifikasi, serta skrip **Quota Budget Guardian** sudah terkonfigurasi.

---

## 2. Daftar Pekerjaan Utama (Checklist Eksekusi)

### A. Setup Modul `Folder 04 Auth & Quota`
- [ ] Membuat/menyiapkan folder `04 Auth & Quota` di dalam Postman Collection tim.
- [ ] Memastikan seluruh request fungsional di luar simulasi burst tetap mematuhi delay minimal `600 ms` antar-request untuk melindungi kuota Free tier (1.000 request/bulan).

### B. `TC-QTA-01` & `TC-QTA-02` — Pengujian Autentikasi Positif & Negatif
- [ ] Membuat request perbandingan metode autentikasi valid: **Bearer key** vs **query key**.
- [ ] Membuat skenario negatif **tanpa API key** dan memvalidasi respons **401 Unauthorized**.
- [ ] Membuat skenario negatif dengan **API key salah/tidak valid** dan memvalidasi respons **401 Unauthorized**.
- [ ] Menambahkan skrip assertion `pm.test` untuk memastikan status HTTP sesuai ekspektasi dan tidak ada respons `5xx` (*Internal Server Error*).

### C. `TC-QTA-03` — Pengujian Burst Rate Limit (`429 Too Many Requests`)
- [ ] Menyiapkan skenario burst terkontrol di **Postman Collection Runner** secara **terisolasi** (terpisah dari run fungsional lain).
- [ ] Mengirimkan **25–30 request cepat** dengan **delay `0 ms`** dalam satu jendela waktu **< 10 detik**.
- [ ] Memvalidasi dan membuktikan munculnya status **HTTP 429 Too Many Requests** dari edge Cloudflare.
- [ ] Menyimpan bukti log eksekusi ke dalam file **`burst_rate_limit.json`**.

### D. `TC-QTA-04` — Pengujian *Cool-down Recovery*
- [ ] Memberikan jeda waktu tunggu **11–12 detik** setelah status `429` terpicu (melewati jendela pemulihan 10 detik).
- [ ] Mengirim request ulang dan memverifikasi API kembali normal merespons **200 OK**.
- [ ] Mencatat header **`Retry-After`** dari respons `429`.

### E. `TC-QTA-05` — Simulasi Kuota Habis (`403`) & Verifikasi Quota Guardian
- [ ] Menyiapkan **Postman Mock Server** yang mengembalikan simulasi status **HTTP 403 Forbidden** (kondisi kuota habis) agar tidak menguras kuota API key riil.
- [ ] Menjalankan pengujian terhadap Mock Server untuk memvalidasi penanganan status `403`.
- [ ] Memverifikasi skrip auto-stop **Quota Guardian** bekerja menghentikan eksekusi ketika menyentuh kondisi kuota habis / `403`.

### F. *Defect Tracking* & Pelaporan Bug di Jira Software
- [ ] Mencatat setiap *defect*/bug yang ditemukan pada pengujian Auth, Rate Limit, & Quota ke **Jira Software**.
- [ ] Mengoordinasikan dan mendokumentasikan seluruh **deviasi antara perilaku aktual API pihak ketiga dan dokumentasi resmi** ke Jira (termasuk temuan dari rekan tim jika ada).
- [ ] Memastikan setiap tiket Jira ditulis terpusat menggunakan format struktur ***Steps to Reproduce*** yang jelas.
- [ ] Memastikan tidak ada tiket bug berstatus *Critical* atau *High* yang masih *Open* pada skrip tim sebelum penutupan.

---

## 3. Batasan yang Tidak Dikerjakan (*Out-of-Scope*)
- Tidak melakukan pengujian UI berbasis web browser (Cypress).
- Tidak melakukan uji beban masif ribuan *virtual user* (Apache JMeter) maupun penetrasi keamanan lanjutan (SQL Injection, XSS, *brute force*).
- Tidak menguji endpoint di luar modul Negara v5 (Currencies API, Geolocation IP API, User-Agent API, versi *deprecated* v1–v3.1) maupun fitur paket berbayar (Enterprise/Paid tiers).
- Tidak melakukan pengujian destruktif yang sengaja menguras habis kuota bulanan 1.000 request pada *live API key*.

---

## 4. Checklist Output Wajib & Kriteria Keluar (*Exit Criteria*)
Sebelum dinyatakan selesai, pastikan seluruh artefak berikut sudah terkumpul dan terverifikasi:
- [ ] **100% Test Case tereksekusi** (`TC-QTA-01` s.d. `TC-QTA-05`) melalui Postman Collection Runner maupun Newman CLI.
- [ ] **SLA waktu respons server rata-rata < 1000 ms** pada request fungsional (dengan delay minimal `600 ms` antar-request).
- [ ] **Postman Collection JSON** (`Folder 04 Auth & Quota`) sudah lengkap dengan assertion `pm.test`.
- [ ] **Postman Environment JSON** sudah **dikosongkan nilai API key-nya** sebelum dikumpulkan.
- [ ] **Log `burst_rate_limit.json`** tersedia sebagai bukti pengujian `429`.
- [ ] **Rangkuman tiket defect/deviasi di Jira Software** lengkap dengan *Steps to Reproduce*.
- [ ] **Dokumentasi Test Case** (Positive/Negative/Boundary) dan **visualisasi hasil test run** (screenshot Postman Collection Runner & Newman HTML report) terkumpul bersama tim.

---

## 5. Catatan Administratif Dokumen
* Pada dokumen sumber terdapat perbedaan nomor kelompok: nama file & cover Turnitin tertulis **Kelompok 9**, sedangkan pada isi dokumen (halaman 4) tertulis **Tim QA: Kelompok 4**. Pastikan identitas kelompok diselaraskan sebelum pengumpulan final.
