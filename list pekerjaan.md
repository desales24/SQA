# Daftar Pekerjaan (Task List) — Fransiskus Desales Bayu Priatmoko

**Sumber Acuan:** [Turnitin - Kelompok 9.pdf](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/Turnitin%20-%20Kelompok%209.pdf) (Dokumen Perencanaan Kualitas / *Software Quality Assurance Plan* v1.0 - Sprint 1)  
**Proyek:** Boundary & Parameter Testing pada API Informasi Negara Menggunakan Postman (`REST Countries API v5` — Endpoint: [https://api.restcountries.com/countries/v5](https://api.restcountries.com/countries/v5) | Dokumentasi: [https://restcountries.com/](https://restcountries.com/))  
**Identitas & Peran:**
* **Nama:** Fransiskus Desales Bayu Priatmoko (`20230801109`) — *di dokumen PDF tertulis `Fransiskus Desalaes Bayu Priatmoko`*
* **Peran:** API Tester & Bug Reporter — Auth, Rate Limit & Quota

---

## 1. Prasyarat Sebelum Mulai (*Entry Criteria*)
Pastikan hal-hal berikut sudah siap (termasuk ketergantungan dari Fase 0 milik QA Lead Aqla Harun Ramadhani Johananda):
- [x] Portal dokumentasi ([https://restcountries.com/](https://restcountries.com/)) dan endpoint API v5 ([https://api.restcountries.com/countries/v5](https://api.restcountries.com/countries/v5)) dapat diakses secara online.
- [x] Dokumentasi resmi REST Countries API v5 tersedia di [https://restcountries.com/docs](https://restcountries.com/docs) dan [https://restcountries.com/docs/countries](https://restcountries.com/docs/countries) sebagai pembanding perilaku API.
- [x] Postman v11+ (`pm.test`) dan Newman CLI siap digunakan.
- [x] Fase 0 (*Reconnaissance & Smoke Test*) selesai (`200 OK`): Postman Collection & Environment sudah diinisialisasi, API key Free tier aktif terkonfigurasi di Environment (tipe `secret`), skema `data.objects` & `data.meta` terverifikasi, serta skrip **Quota Budget Guardian** sudah terkonfigurasi.

---

## 2. Daftar Pekerjaan Utama (Checklist Eksekusi)

### A. Setup Modul `Folder 04 Auth & Quota` & Proteksi Kuota/Kredensial
- [x] Membuat/menyiapkan folder `04 Auth & Quota` (beserta sub-folder skenario dan skrip *Quota Budget Guardian*) di Postman ([Collection JSON](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/postmant/REST_Countries_v5_Auth_Quota.postman_collection.json) | [Panduan Postman](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/postmant/panduan.md)).
- [x] Menggabungkan / menyiapkan folder `04 Auth & Quota` sebagai artefak Collection final (dianggap sudah digabung dengan Master Collection tim).
- [x] Memastikan seluruh request menggunakan variabel Environment (`secret`), tanpa *hardcode* API key riil di dalam Postman Collection JSON.
- [x] Memastikan seluruh request fungsional di luar simulasi burst tetap mematuhi delay minimal `600 ms` antar-request untuk melindungi kuota Free tier (`1.000 request/bulan`), serta menjaga rasio gagal `4xx` di *live key* tetap jauh di bawah batas **15%** (`150 request`) agar akun Free tidak berstatus `disabled`.

### B. `TC-QTA-01` & `TC-QTA-02` — Pengujian Autentikasi Positif & Negatif
- [x] **`TC-QTA-01` (Autentikasi Positif):** Membuat request perbandingan metode autentikasi valid (**Bearer key** `Authorization: Bearer ...` vs **query key** `?api-key=...`) dan memvalidasi keduanya merespons **200 OK** dengan payload JSON konsisten (`data.objects` & `data.meta`).
- [x] **`TC-QTA-02` (Autentikasi Negatif):** Membuat skenario negatif **tanpa API key** (`401 Unauthorized`) dan **API key salah/tidak valid** (`401 Unauthorized`).
- [x] Menambahkan skrip assertion `pm.test` untuk memvalidasi status HTTP sesuai ekspektasi, struktur payload (`data.objects` & `data.meta` pada `200 OK`; format `errors[].message` & `errors[].code` pada respons error), waktu respons memenuhi SLA (`< 1000 ms`), dan tidak ada respons `5xx` (*Internal Server Error*).

### C. `TC-QTA-03` — Pengujian Burst Rate Limit (`429 Too Many Requests`)
- [x] Menyiapkan skenario burst terkontrol di **Postman Collection Runner** secara **terisolasi** (terpisah dari eksekusi fungsional / Newman normal).
- [x] Mengirimkan **25–30 request cepat** dengan **delay `0 ms`** dalam satu jendela waktu **< 10 detik** (terbukti `30` request dalam `9,31 detik` via Newman CLI).
- [x] Memvalidasi respons burst terhadap batas `429` & bebas `5xx` *(hasil aktual: 30 request dalam `9,31 detik` seluruhnya `200 OK`, `429 = 0`, `5xx = 0` — diputuskan tidak uji ulang dan dicatat sebagai temuan deviasi resmi di Jira pada bagian 2F)*.
- [x] Menyimpan bukti log eksekusi ke dalam file **[burst_rate_limit.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/burst_rate_limit.json)** (beserta ringkasan rapi [burst_rate_limit_summary.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/burst_rate_limit_summary.json) di folder `dokumentasi/`, API key sudah aman tersensor `<REDACTED_API_KEY>`).

### D. `TC-QTA-04` — Pengujian *Cool-down Recovery*
- [x] Memberikan jeda waktu tunggu **11–12 detik** setelah status `429`/burst terpicu (jeda otomatis `12,3 detik` di Newman & screenshot Runner `03`).
- [x] Mengirim request ulang dan memverifikasi API kembali normal merespons **200 OK** dengan payload `data.objects` & `data.meta` valid, SLA `< 1000 ms` (`687 ms` Runner / `770 ms` Newman), dan tanpa `5xx`.
- [x] Mengecek dan mencatat status header **`Retry-After`** pasca-burst *(tercatat `NOT_RECORDED` karena `429` tidak terpicu pada uji berurutan `0 ms` — dicatat sebagai bagian temuan deviasi di Jira pada bagian 2F)*.

### E. `TC-QTA-05` — Simulasi Kuota Habis (`403`) & Verifikasi Quota Guardian
- [x] Menyiapkan **Postman Mock Server** (beserta *saved example* `403` berformat `errors[]` dan variabel URL di Collection/Environment) yang mengembalikan simulasi status **HTTP 403 Forbidden** (kondisi kuota habis / akun `frozen` setelah *grace period*) agar tidak menguras kuota API key riil.
- [x] Menjalankan pengujian terhadap Mock Server untuk memvalidasi penanganan status `403` dan memastikan tidak ada respons `5xx`.
- [x] Memverifikasi skrip auto-stop **Quota Guardian** bekerja menghentikan eksekusi ketika menyentuh kondisi kuota habis / `403`.

### F. *Defect Tracking* & Pelaporan Bug di Jira Software (*Bug Reporter*)
- [x] Mencatat secara terpusat setiap *defect*/bug dari pengujian modul *Auth, Rate Limit, & Quota* maupun bug skrip/temuan modul tim lainnya ke **Jira Software** (tiket `SQA-3` Bug deviasi & `SQA-4` Task verifikasi pada Board `SQA` — [jira.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/jira.png) | [Panduan Jira](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/jira/panduan_jira.md)).
- [x] Mengoordinasikan dan mendokumentasikan seluruh **deviasi antara perilaku aktual API pihak ketiga dan dokumentasi resmi** ke Jira (`SQA-3`: *Edge Cloudflare tidak memicu HTTP 429 pada burst berurutan 30 request `0 ms` dalam `< 10 detik`* & `Retry-After = NOT_RECORDED`).
- [x] Memastikan setiap tiket Jira ditulis menggunakan format struktur ***Steps to Reproduce*** yang jelas tanpa membocorkan API key aktif pada teks maupun screenshot ([jira.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/jira.png) & [Panduan Jira](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/jira/panduan_jira.md)).
- [x] Memastikan tidak ada tiket bug berstatus *Critical* atau *High* yang masih *Open* pada skrip tim serta tidak ada respons `5xx` dari server sebelum penutupan (`SQA-3` & `SQA-4` berprioritas `Medium`, `0` bug `Critical`/`High`, `0` respons `5xx`).

### G. Dokumentasi Test Case & Bukti Visual Eksekusi
- [x] Menyusun dokumentasi Test Case milik sendiri (`TC-QTA-01` s.d. `TC-QTA-05`) yang mencakup klasifikasi *Positive*, *Negative*, dan *Boundary/Rate-Limit* ([Laporan Markdown](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/laporan/Laporan_Pengujian_Modul_04_Auth_dan_Quota.md) | [Laporan Word .docx](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/laporan/Laporan_Pengujian_Modul_04_Auth_dan_Quota.docx)).
- [x] Menjalankan request fungsional (`TC-QTA-01`, `TC-QTA-02`, `TC-QTA-04` dengan delay minimal `600 ms`) serta `TC-QTA-05` melalui **Postman Collection Runner** dan **Newman CLI** ([Panduan Newman](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/newman_cli/panduan.md)) untuk menghasilkan **Newman HTML report**: [Functional Auth](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_functional_auth_report.html), [Mock 403](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_mock_quota_403_report.html), [Cool-down](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_cooldown_recovery_report.html), dan [Burst](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_burst_report.html).
- [x] Mengambil **screenshot Postman Collection Runner** sebagai bukti eksekusi seluruh skenario `TC-QTA-01` s.d. `TC-QTA-05`: [persiapan.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/persiapan.png), [01 - Functional Auth](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/01%20-%20Functional%20Auth%20%28TC-QTA-01%20%26%20TC-QTA-02%29.png), [02 - Burst Rate Limit](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/02%20-%20Burst%20Rate%20Limit%20%28TC-QTA-03%20-%20Isolated%2025-30x%2C%200ms%29.png), [03 - Cool-down Recovery](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/03%20-%20Cool-down%20Recovery%20%28TC-QTA-04%20-%20Wait%2011-12s%29.png), dan [04 - Mock Quota 403](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/04%20-%20Mock%20Quota%20403%20%26%20Quota%20Guardian%20%28TC-QTA-05%29.png).

---

## 3. Batasan yang Tidak Dikerjakan (*Out-of-Scope*)
- Tidak melakukan pengujian UI berbasis web browser (Cypress).
- Tidak melakukan uji beban masif ribuan *virtual user* (Apache JMeter) maupun penetrasi keamanan lanjutan (SQL Injection, XSS, *brute force*).
- Tidak menguji endpoint di luar modul Negara v5 (Currencies API, Geolocation IP API, User-Agent API, versi *deprecated* v1–v3.1) maupun fitur paket berbayar (Enterprise/Paid tiers).
- Tidak melakukan pengujian destruktif yang sengaja menguras habis kuota bulanan 1.000 request pada *live API key*.

---

## 4. Checklist Output Wajib & Kriteria Keluar (*Exit Criteria*)
Sebelum dinyatakan selesai, pastikan seluruh artefak milik Fransiskus sudah terkumpul dan terverifikasi:
- [x] **100% Test Case tereksekusi (`TC-QTA-01` s.d. `TC-QTA-05`):** skenario fungsional (`TC-QTA-01`, `02`, `04`) & Mock (`TC-QTA-05`) tereksekusi via Postman Collection Runner / Newman CLI, serta skenario burst (`TC-QTA-03`) tereksekusi terisolasi di Postman Collection Runner.
- [x] **SLA waktu respons server rata-rata < 1000 ms** pada request fungsional (dengan delay minimal `600 ms` antar-request) dan **tidak ada respons `5xx`** pada seluruh test case.
- [x] **Postman Collection JSON** ([REST_Countries_v5_Auth_Quota.postman_collection.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/REST_Countries_v5_Auth_Quota.postman_collection.json) — `Folder 04 Auth & Quota`) lengkap dengan assertion `pm.test` (status HTTP, payload `data.objects` & `data.meta`, no `5xx`, SLA `< 1000 ms`), *saved example*/konfigurasi Mock `403`, dan tanpa API key *hardcoded*.
- [x] **Postman Environment JSON** ([REST_Countries_v5_Auth_Quota.postman_environment.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/REST_Countries_v5_Auth_Quota.postman_environment.json)) sudah **dikosongkan nilai API key-nya** (`"value": ""` pada `api_key`).
- [x] **Log [burst_rate_limit.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/burst_rate_limit.json)** tersedia di folder `dokumentasi/` sebagai bukti pengujian burst dan bersih dari kebocoran API key.
- [x] **Rangkuman tiket defect/deviasi di Jira Software** lengkap dengan *Steps to Reproduce*, serta tidak ada bug *Critical*/*High* berstatus *Open* pada skrip tim ([jira.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/jira.png) | [Panduan Jira](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/jira/panduan_jira.md) — `SQA-3` & `SQA-4` prioritas `Medium`, `0` `Critical`/`High`).
- [x] **Dokumentasi Test Case** (`TC-QTA-01` s.d. `TC-QTA-05` — *Positive/Negative/Boundary*) dan **visualisasi hasil test run** (screenshot Postman Collection Runner & Newman HTML report) siap terkumpul bersama tim ([Laporan Markdown](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/laporan/Laporan_Pengujian_Modul_04_Auth_dan_Quota.md) | [Laporan Word .docx](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/laporan/Laporan_Pengujian_Modul_04_Auth_dan_Quota.docx)).

---

## 5. Catatan Administratif Dokumen
* Pada dokumen sumber terdapat perbedaan nomor kelompok dan label periode: nama file & cover Turnitin tertulis **Kelompok 9 - UTS**, sedangkan isi dokumen halaman 4 tertulis **Tim QA: Kelompok 4**. Pastikan identitas kelompok diselaraskan sebelum pengumpulan final.
* Pada halaman 4 dan 8 dokumen PDF tertulis `Fransiskus Desalaes Bayu Priatmoko` (`Desalaes`); pastikan ejaan nama diperbaiki menjadi **Fransiskus Desales Bayu Priatmoko** pada dokumen final jika dibutuhkan.
* Link [https://restcountries.com/](https://restcountries.com/) adalah portal & dokumentasi resmi REST Countries ([/docs](https://restcountries.com/docs), [/docs/countries](https://restcountries.com/docs/countries)), sedangkan *base URL* endpoint API v5 yang digunakan pada pengujian (sesuai laporan PDF hal. 4–5 dan dokumentasi resmi) adalah [https://api.restcountries.com/countries/v5](https://api.restcountries.com/countries/v5); pastikan keduanya dibedakan dengan benar di Postman Environment dan dokumen final tim.
