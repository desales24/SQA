# Laporan Pengujian API — Modul `04 Auth & Quota` (REST Countries API v5)

**Judul Proyek Tim:** *Boundary & Parameter Testing* pada API Informasi Negara Menggunakan Postman (`REST Countries API v5`)  
**Unit / Kelompok:** Kelompok 4 — Pengujian Parameter Filter Geografis dan Penanganan Kuota API *(catatan: berkas cover/nama file Turnitin UTS tertulis `Kelompok 9 - UTS`, sedangkan isi resmi dokumen SQA Plan, daftar kelompok mata kuliah, dan Board Jira tertulis **Kelompok 4**)*  
**Versi Laporan:** 1.0 (Sprint 1 — Finalisasi Modul `04 Auth & Quota`)  
**Penyusun / Penguji:** **Fransiskus Desales Bayu Priatmoko** (`20230801109`) *(koreksi penulisan dari `Fransiskus Desalaes Bayu Priatmoko` pada dokumen acuan PDF hal. 4 & 8)*  
**Peran dalam Tim:** *API Tester & Bug Reporter — Auth, Rate Limit & Quota*  
**Objek Pengujian:**
* **Base URL Endpoint API v5:** [https://api.restcountries.com/countries/v5](https://api.restcountries.com/countries/v5)
* **Portal & Dokumentasi Resmi Pembanding:** [https://restcountries.com/](https://restcountries.com/) ([/docs](https://restcountries.com/docs) & [/docs/countries](https://restcountries.com/docs/countries))

---

## Ringkasan Eksekutif

Laporan ini mendokumentasikan hasil perencanaan, perancangan skenario uji, otomasi, verifikasi keamanan kuota, dan pelaporan deviasi/bug untuk **Modul `04 Auth & Quota`** pada **REST Countries API v5** menggunakan **Postman v11+** (*Collection Runner* & *Mock Server*), **Newman CLI v6.2.3**, serta **Jira Software** (*Project `QA Testing Kelompok 4` / `SQA`*).

Seluruh **5 kelompok Test Case (`TC-QTA-01` s.d. `TC-QTA-05`)** yang mencakup pengujian **Positive**, **Negative**, dan **Boundary / Rate-Limit** telah tereksekusi **100%**:
* **Autentikasi Positif & Negatif (`TC-QTA-01` & `TC-QTA-02`):** **18/18 assertions PASSED** di Postman Runner (rata-rata `372 ms`) dan **18/18 assertions PASSED** di Newman CLI (rata-rata `448 ms`), memenuhi SLA `< 1000 ms` tanpa error `5xx`.
* **Burst Rate Limit (`TC-QTA-03`):** Terkirim **30 request terisolasi** (`delay 0 ms`) dalam **9,31 detik (`9.314 ms`)** via Newman CLI (rata-rata `249,77 ms`) dan `10s 311ms` via Postman Runner (`265 ms`). Seluruh 30 request kembali **`200 OK`** (`http429 = 0`, `http5xx = 0`), sehingga teridentifikasi sebagai **deviasi perilaku aktual API pihak ketiga terhadap dokumentasi resmi** (*> 20 req / 10s -> 429*) dan dicatat resmi pada Jira **`SQA-3`**.
* **Cool-down Recovery (`TC-QTA-04`):** Setelah jeda **11–12 detik**, endpoint kembali merespons **`200 OK`** valid (**4/4 assertions PASSED**; Runner `687 ms`, Newman `770 ms`), header `Retry-After` tercatat `NOT_RECORDED` karena `429` tidak terpicu.
* **Simulasi Kuota Habis & Proteksi Otomatis (`TC-QTA-05`):** Mock Server mengembalikan **`403 Forbidden`** sesuai skema error resmi, dan skrip **Quota Budget Guardian** berhasil menghentikan request lanjutan (`TC-QTA-05b`) secara otomatis (**4/4 assertions PASSED** di Runner & Newman).
* **Jira Software & Kriteria Keluar:** Tiket deviasi **`SQA-3` (`Bug`, Priority `Medium`)** dan tiket verifikasi **`SQA-4` (`Task`, Priority `Medium`, `Done`)** telah dibuat tanpa kebocoran API key, dengan **0 bug `Critical`/`High` berstatus `Open`** dan **0 respons `5xx`**.

---

## Bab 1 — Latar Belakang, Alasan Pengujian (*Why*), dan Tujuan (*For What*)

### 1.1 Mengapa Pengujian Ini Perlu Dilakukan (*Why*)

Integrasi API eksternal pihak ketiga (*REST Countries API v5*) membawa sejumlah risiko teknis, keamanan, dan operasional yang tidak terlihat hanya dengan mencoba satu kali request sukses (*happy path*):

1. **Risiko Keamanan Kredensial (*Credential Exposure*):**  
   API v5 menggunakan API key (`Authorization: Bearer` maupun query parameter `?api-key=`). Jika API key tertulis langsung (*hardcoded*) di dalam Postman Collection JSON, log terminal/Newman, atau dokumentasi bug, kredensial dapat bocor ke repositori publik atau disalahgunakan pihak lain.
2. **Keterbatasan Ketat Kuota Paket *Free Tier* (`1.000 request/bulan`):**  
   Sesuai dokumentasi resmi REST Countries, akun *Free tier* memiliki batas **1.000 request per bulan** serta aturan penalti akun:
   * Jika rasio error klien **`4xx` melebihi 15%** (atau 150 request pada paket Free), API key berisiko berstatus **`disabled`**.
   * Jika kuota bulanan habis melewati *grace period*, akun berisiko berstatus **`frozen`** (`403 Forbidden`) hingga siklus penagihan bulan berikutnya.  
   Oleh karena itu, pengujian harus dikontrol ketat menggunakan jeda minimal (`600 ms`), *session budget cap*, dan **Mock Server** untuk skenario kuota habis agar *live API key* kelompok tidak terblokir di tengah proyek.
3. **Risiko Ketidaksinkronan Kontrak Data & Penanganan Error di Aplikasi Klien:**  
   Aplikasi klien membutuhkan kepastian bahwa respons `200 OK` selalu konsisten antara metode header `Bearer` dan query parameter `?api-key=`, serta error autentikasi (`401`) selalu mengembalikan struktur JSON terstandar (`errors[].message` dan `errors[].code`) — bukan error tidak terduga atau kegagalan server `5xx`.
4. **Potensi Perbedaan Perilaku Server Nyata vs Dokumentasi Resmi (*API Deviation*):**  
   Dokumentasi resmi menyatakan batas laju (*rate limit*) berada di atas **20 requests per 10 seconds** melalui *edge* Cloudflare (`HTTP 429 Too Many Requests`). Tanpa pembuktian empiris melalui uji *burst* terisolasi dan *cool-down recovery*, tim tidak mengetahui apakah mekanisme throttling benar-benar aktif untuk pola request berurutan (*sequential*) dan apakah header `Retry-After` benar-benar dikirimkan oleh server.
5. **Kebutuhan Transparansi & Pemisahan Masalah di Jira Software:**  
   Jika terjadi ketidaksesuaian antara hasil uji dan dokumentasi resmi, tim memerlukan pencatatan bug/deviasi terpusat (*Steps to Reproduce* yang jelas dan bebas API key) agar masalah pihak ketiga tidak disalahpahami sebagai kesalahan skrip anggota tim.

### 1.2 Untuk Apa Pengujian Ini Dilakukan (*For What / Purpose*)

Pengujian Modul `04 Auth & Quota` dilakukan untuk mencapai tujuan berikut:

1. **Memastikan Kepatuhan & Konsistensi Autentikasi API:** Memverifikasi bahwa autentikasi valid diterima secara konsisten baik lewat header `Authorization: Bearer` maupun query `?api-key=`, sedangkan permintaan tanpa API key atau API key tidak valid ditolak dengan tepat (`401 Unauthorized`).
2. **Melindungi Kuota & Kredensial Tim Selama Otomasi Berjalan:** Memastikan setiap file `.json` yang dibagikan kosong dari nilai `api_key` riil, log Newman tersensor otomatis (`<REDACTED_API_KEY>`), dan skrip **Quota Budget Guardian** menghentikan eksekusi otomatis saat menyentuh batas sesi (`session_budget_max`) atau kondisi kuota habis (`403 Forbidden`).
3. **Mengukur Ketahanan *Rate Limiting* & *Cool-down Recovery*:** Memvalidasi bagaimana *edge* Cloudflare merespons lonjakan 30 request cepat (`delay 0 ms` dalam `< 10 detik`) serta memastikan layanan pulih normal (`200 OK`, SLA `< 1000 ms`, tanpa `5xx`) setelah jeda pemulihan `11–12 detik`.
4. **Membuktikan Penanganan Kondisi Kuota Habis Tanpa Biaya/Kerusakan Akun:** Menggunakan *Postman Mock Server* (`TC-QTA-05`) untuk memvalidasi respons `403 Forbidden` dan kerja *auto-stop* `setNextRequest(null)` tanpa menghabiskan satu pun kuota produksi untuk skenario error kuota.
5. **Memenuhi Standar Kualitas (*Exit Criteria*) Tim QA:** Memastikan rata-rata waktu respons request fungsional `< 1000 ms`, nol respons `5xx`, 100% test case tereksekusi di Postman Runner dan Newman CLI, serta seluruh temuan deviasi terdokumentasi rapi di Jira Software.

---

## Bab 2 — Ruang Lingkup, Lingkungan, dan Strategi Pengujian

### 2.1 Ruang Lingkup Khusus Peran (*In-Scope* & *Out-of-Scope*)

* **Area yang Diuji (*In-Scope*):**
  * Setup modul `04 Auth & Quota`, proteksi Environment (`secret`), serta skrip pengaman *Quota Budget Guardian*.
  * `TC-QTA-01` & `TC-QTA-02`: Autentikasi valid (Bearer vs query param) dan negatif (`401` tanpa key / key salah).
  * `TC-QTA-03`: Simulasi *burst rate limit* terisolasi 25–30 request (`delay 0 ms`, target `< 10 detik`).
  * `TC-QTA-04`: Pengujian *cool-down recovery* setelah jeda `11–12 detik` dan pencatatan header `Retry-After`.
  * `TC-QTA-05`: Simulasi `403 Forbidden` (kuota habis) via *Postman Mock Server* + verifikasi auto-stop *Quota Budget Guardian*.
  * Pelaporan terpusat defect & deviasi API pihak ketiga di Jira Software (`Bug Reporter`).
* **Batasan yang Tidak Dikerjakan (*Out-of-Scope*):**
  * Pengujian UI berbasis web browser (Cypress).
  * Pengujian beban masif ribuan *virtual user* simultan (Apache JMeter) maupun penetrasi keamanan lanjutan (SQLi, XSS, *brute force*).
  * Endpoint di luar modul Negara v5 (*Currencies*, *Geolocation IP*, *User-Agent*, versi *deprecated* `v1`–`v3.1`) atau fitur paket berbayar (*Paid/Enterprise*).
  * Pengujian destruktif yang sengaja menghabiskan kuota bulanan 1.000 request pada *live API key*.

### 2.2 Lingkungan & Alat Bantu (*Test Environment & Tools*)

| Komponen | Spesifikasi / Nilai yang Digunakan |
| :--- | :--- |
| **Target API v5** | `https://api.restcountries.com/countries/v5` |
| **Dokumentasi Pembanding** | `https://restcountries.com/docs` & `https://restcountries.com/docs/countries` |
| **Paket Akun API** | Free Tier (`1.000 requests/bulan`) |
| **Edge POP Tercatat** | Cloudflare Singapura (`SIN` — *cfRay*: `a6955d5a98f2f93b-SIN` s.d. `a6955d91eceff93b-SIN`) |
| **Alat Pengujian Utama** | Postman v11+ (*Collection Runner*, *Console*, *Mock Server*, `pm.test`) |
| **Otomasi & Ekspor Laporan** | Newman CLI `v6.2.3` + `newman-reporter-htmlextra` (Node.js `v26.15.0`) |
| **Manajemen Defect** | Jira Software Cloud — Board `QA Testing Kelompok 4` (`SQA`) |

### 2.3 Konfigurasi Pengaman Eksekusi (*Quota & Security Safeguards*)

1. **Kerahasiaan Kredensial (`secret` + Sanitasi Otomatis):**  
   Di [Environment JSON](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/REST_Countries_v5_Auth_Quota.postman_environment.json), variabel `api_key` bertipe `secret` dan bernilai kosong (`""`) pada file ekspor JSON. Pada eksekusi CLI (`newman_cli/run_auth_quota_newman.ps1`), setiap kemunculan API key asli di log mentah otomatis diganti menjadi `<REDACTED_API_KEY>`.
2. **Proteksi Kuota Fungsional:**  
   Uji fungsional (`01 - Functional Auth` dan `03 - Cool-down Recovery`) dijalankan dengan jeda minimal **`600 ms`** antar-request dan memakai endpoint target ringan (`names.common/Indonesia` dan `codes.alpha_2/ID?response_fields=names.common,codes.alpha_2`).
3. **Skrip *Quota Budget Guardian* (Level Folder `04 Auth & Quota`):**  
   * *Pre-request script* memantau penghitung `session_request_count` terhadap `session_budget_max` (`100` request/sesi) ketika `enable_quota_guardian = true`.
   * *Test script* langsung mendeteksi respons `HTTP 403`: mengubah `quota_guardian_triggered = true` dan memanggil `pm.execution.setNextRequest(null)` (atau fallback `postman.setNextRequest(null)`) untuk menghentikan antrean request berikutnya seketika.

---

## Bab 3 — Test Apa yang Dilakukan (*Test Cases & Hasil Eksekusi*)

Secara keseluruhan, Modul `04 Auth & Quota` terdiri dari **5 kelompok skenario (8 request Postman)** yang diklasifikasikan ke dalam **Positive Test**, **Negative Test**, dan **Boundary / Rate-Limit Test**.

### 3.1 Matriks Ringkasan Test Case (`TC-QTA-01` s.d. `TC-QTA-05`)

| Kode TC | Nama Skenario | Klasifikasi | Endpoint / Target | Status Diharapkan | Hasil Aktual | Status Akhir |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`TC-QTA-01a`** | Valid Auth (*Bearer Header*) | **Positive** | `GET {{base_url}}/names.common/Indonesia` (`Authorization: Bearer`) | `200 OK`, schema v5 valid, SLA `< 1000 ms`, no `5xx` | `200 OK` (`650 ms` single / `722 ms` Runner), 5/5 PASSED | **PASSED** |
| **`TC-QTA-01b`** | Valid Auth (*Query Param* `api-key`) | **Positive** | `GET {{base_url}}/names.common/Indonesia?api-key={{api_key}}` | `200 OK`, payload identik dengan `TC-QTA-01a`, SLA `< 1000 ms` | `200 OK` (`227 ms` single / `267 ms` Runner), 5/5 PASSED | **PASSED** |
| **`TC-QTA-02a`** | Negative Auth (*No API Key*) | **Negative** | `GET {{base_url}}/names.common/Indonesia` (tanpa key) | `401 Unauthorized`, `errors[].code = general.auth_key_missing`, SLA `< 1000 ms` | `401 Unauthorized` (`256 ms` single / `252 ms` Runner), 4/4 PASSED | **PASSED** |
| **`TC-QTA-02b`** | Negative Auth (*Invalid API Key*) | **Negative** | `GET {{base_url}}/names.common/Indonesia` (`Bearer {{invalid_api_key}}`) | `401 Unauthorized`, `errors[].code = general.auth_key_not_found`, SLA `< 1000 ms` | `401 Unauthorized` (`271 ms` single), 4/4 PASSED | **PASSED** |
| **`TC-QTA-03`** | Burst Rate Limit (`30x`, `0 ms`, `< 10s`) | **Boundary / Rate-Limit** | `GET {{base_url}}/codes.alpha_2/ID?response_fields=names.common,codes.alpha_2` | Memicu `429 Too Many Requests` setelah > 20 req / 10 detik, no `5xx` | **30/30 request `200 OK`** dalam **9,31 detik** (`429 = 0`, `5xx = 0`) | **DEVIATION (`SQA-3`)** |
| **`TC-QTA-04`** | Cool-down Recovery (`11–12s` wait) | **Boundary / Recovery** | `GET {{base_url}}/codes.alpha_2/ID?response_fields=names.common,codes.alpha_2` | Pulih `200 OK`, schema valid, SLA `< 1000 ms`, catat `Retry-After` | `200 OK` (`687 ms` Runner / `770 ms` Newman), 4/4 PASSED; `Retry-After: NOT_RECORDED` | **PASSED** *(catatan `SQA-3`)* |
| **`TC-QTA-05a`** | Simulated Quota Exhausted (*Mock 403*) | **Negative** | `GET {{mock_base_url}}/countries/v5/names.common/Indonesia` | Mock `403 Forbidden`, format JSON `errors[]`, aktifkan Quota Guardian | `403 Forbidden` (`1.07s` single / `946 ms` Runner), `account.quota_exceeded`, 4/4 PASSED | **PASSED** |
| **`TC-QTA-05b`** | Guarded Follow-up Request | **Negative / Safety** | `GET {{mock_base_url}}/countries/v5/codes.alpha_2/ID` | Harus **berhenti/tidak dieksekusi** karena `setNextRequest(null)` | **Tidak tereksekusi** pada Runner & Newman (auto-stop berhasil) | **PASSED** |

---

### 3.2 Detail Rincian Setiap Pengujian

#### 1. `TC-QTA-01` — Pengujian Autentikasi Positif (*Bearer Header* vs *Query Param*)
* **Kategori:** *Positive Test*
* **Tujuan Spesifik:** Memverifikasi dua metode pengiriman API key yang didukung dokumentasi (`Authorization: Bearer {{api_key}}` dan query parameter `?api-key={{api_key}}`) bekerja identik pada endpoint v5.
* **Sub-skenario yang Dijalankan:**
  * **`TC-QTA-01a` (Bearer Header):** `GET {{base_url}}/names.common/Indonesia` dengan header `Authorization: Bearer {{api_key}}`.
  * **`TC-QTA-01b` (Query Param):** `GET {{base_url}}/names.common/Indonesia?api-key={{api_key}}`.
* **Assertion `pm.test` yang Diterapkan (10 Assertions Total):**
  * Status code `200 OK` dan kode `< 500` (*No 5xx Internal Server Error*).
  * Waktu respons `< 1000 ms`.
  * Header `Content-Type` mengandung `application/json` (pada `TC-QTA-01a`).
  * Skema v5 valid (`data.objects` berupa array non-kosong dan `data.meta.total` bertipe angka), disertai penyimpanan *snapshot* Bearer (`qta01_bearer_snapshot`).
  * Konsistensi payload `TC-QTA-01b` (nilai `total`, `count`, `alpha2`, dan `commonName`) identik dengan *snapshot* `TC-QTA-01a`.
* **Hasil Aktual & Bukti:**
  * *Single Send Postman:* `TC-QTA-01a` **`200 OK` (`650 ms`, `3.07 KB`, 5/5 PASSED)**; `TC-QTA-01b` **`200 OK` (`227 ms`, `3.07 KB`, 5/5 PASSED)** dengan data `common: "Indonesia"`, `official: "Republic of Indonesia"`.
  * Bukti Visual: [TC-QTA-01a.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-01a.png) dan [TC-QTA-01b.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-01b.png).

#### 2. `TC-QTA-02` — Pengujian Autentikasi Negatif (*Tanpa Key* & *API Key Tidak Valid*)
* **Kategori:** *Negative Test*
* **Tujuan Spesifik:** Memastikan sistem menolak permintaan tidak sah dengan status `HTTP 401 Unauthorized` dan pesan error terstruktur tanpa membocorkan informasi sensitif maupun memicu error server `5xx`.
* **Sub-skenario yang Dijalankan:**
  * **`TC-QTA-02a` (No API Key):** `GET {{base_url}}/names.common/Indonesia` tanpa header `Authorization` dan tanpa query parameter `api-key`.
  * **`TC-QTA-02b` (Invalid API Key):** `GET {{base_url}}/names.common/Indonesia` dengan header `Authorization: Bearer {{invalid_api_key}}` (`rc_live_invalid_test_00000000`).
* **Assertion `pm.test` yang Diterapkan (8 Assertions Total):**
  * Status code `401 Unauthorized` dan bebas `5xx`.
  * Waktu respons `< 1000 ms`.
  * Format JSON error terstandar (`errors` berupa array non-kosong dengan properti `message` dan `code`).
* **Hasil Aktual & Bukti:**
  * `TC-QTA-02a` merespons **`401 Unauthorized` (`256 ms`, `686 B`, 4/4 PASSED)** dengan body `{"errors":[{"message":"Authorization key required.","code":"general.auth_key_missing"}]}`.
  * `TC-QTA-02b` merespons **`401 Unauthorized` (`271 ms`, `695 B`, 4/4 PASSED)** dengan body `{"errors":[{"message":"No matching authorization key found.","code":"general.auth_key_not_found"}]}`.
  * **Eksekusi Gabungan Folder `01 - Functional Auth` (delay `600 ms`):**
    * **Postman Collection Runner:** `4` request (`1` iterasi), durasi `4s 647ms`, rata-rata waktu respons **`372 ms`**, **18/18 assertions PASSED**, `0` Failed ([01 - Functional Auth.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/01%20-%20Functional%20Auth%20%28TC-QTA-01%20%26%20TC-QTA-02%29.png)).
    * **Newman CLI:** `4` request (`1` iterasi), durasi `4.5s`, rata-rata waktu respons **`448 ms`**, **18/18 assertions PASSED**, `0` Failed ([newman_functional_auth_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_functional_auth_report.html)).
  * Bukti Visual Tambahan: [TC-QTA-02a.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-02a.png) & [TC-QTA-02b.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-02b.png).

#### 3. `TC-QTA-03` — Pengujian *Burst Rate Limit* (`429 Too Many Requests`)
* **Kategori:** *Boundary / Rate-Limit Test* (terisolasi dari uji fungsional)
* **Tujuan Spesifik:** Membuktikan batas *rate limiting* yang tertulis pada dokumentasi resmi REST Countries (`/docs#rate-limiting`: > 20 request dalam 10 detik memicu `HTTP 429` di Cloudflare edge).
* **Langkah Pengujian:**
  * Mengirimkan `30` request berurutan (*sequential*) dengan **delay `0 ms`** ke endpoint ringan:  
    `GET {{base_url}}/codes.alpha_2/ID?response_fields=names.common,codes.alpha_2`
  * Dijalankan terisolasi pada Postman Collection Runner (`30` iterasi) dan Newman CLI (`run.cmd -Mode burst`, `30` iterasi).
* **Hasil Aktual:**
  * **Newman CLI** (`2026-12-13 20:37:36.561` s.d. `20:37:45.875 +07:00`):
    * Total request: **`30`** dalam durasi **`9.314 ms` (`9,31 detik`, berada di dalam jendela `< 10 detik`)**.
    * Rata-rata waktu respons: **`249,77 ms`** (`249 ms` di laporan HTML; rentang terpantau `210 ms` s.d. `798 ms`).
    * Distribusi status: **`200 OK = 30`**, **`429 = 0`**, **`5xx = 0`**.
    * Header `Retry-After`: `null` pada seluruh 30 request.
    * Hasil assertion (`31` total): **30 PASSED** (seluruh request `200`/`429` dan bebas `5xx`) dan **1 FAILED** di iterasi ke-30 (`TC-QTA-03: Burst triggered HTTP 429 Too Many Requests from Cloudflare edge | AssertionError: expected +0 to be above +0`).
  * **Postman Collection Runner:** `30` iterasi selesai dalam `10s 311ms`, rata-rata `265 ms`, **30 PASSED / 1 FAILED** (seluruh 30 request mengembalikan `200 OK`).
* **Analisis & Keputusan Teknis:**  
  Eksekusi berurutan (*sequential*) memiliki jeda alami *round-trip* jaringan `~250 ms/request` (`~3,2 req/detik`), sehingga walaupun 30 request selesai dalam `9,31 detik` (< 10 detik), batas threshold edge Cloudflare POP `SIN` tidak terpicu. Sesuai prinsip perlindungan kuota (*Out-of-Scope* pengujian beban paralel masif), **pengujian tidak diulang untuk memaksa `429`** dan ketidaksesuaian ini ditetapkan sebagai **Temuan Deviasi Resmi API Pihak Ketiga (*Third-Party API Deviation*)** di Jira (`SQA-3`).
* **Bukti:** [02 - Burst Rate Limit.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/02%20-%20Burst%20Rate%20Limit%20%28TC-QTA-03%20-%20Isolated%2025-30x%2C%200ms%29.png), [burst_rate_limit.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/burst_rate_limit.json), [burst_rate_limit_summary.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/burst_rate_limit_summary.json), dan [newman_burst_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_burst_report.html).

#### 4. `TC-QTA-04` — Pengujian *Cool-down Recovery* (Jeda `11–12 Detik`)
* **Kategori:** *Boundary / Recovery Test*
* **Tujuan Spesifik:** Memverifikasi kestabilan layanan pasca-burst setelah jeda `11–12 detik` dan mencatat keberadaan header `Retry-After` dari fase burst sebelumnya.
* **Langkah Pengujian:**
  * Menunggu minimal `11–12 detik` setelah `TC-QTA-03` selesai (jeda otomatis `11.500 ms` melalui variabel `cooldown_wait_ms` pada Newman CLI, total durasi `12.3s`), lalu mengirim:  
    `GET {{base_url}}/codes.alpha_2/ID?response_fields=names.common,codes.alpha_2`
* **Hasil Aktual:**
  * **Postman Collection Runner:** `1` iterasi, status **`200 OK` (`687 ms`, `825 B`)**, **4/4 assertions PASSED** (`recovered 200 OK`, no `5xx`, SLA `< 1000 ms`, valid schema `data.objects` & `data.meta`). Console log mencatat: `"[TC-QTA-04] Catatan Header Retry-After dari respons 429 sebelumnya: NOT_RECORDED"`.
  * **Newman CLI:** `1` request (`1` iterasi), total durasi `12.3s`, waktu respons API **`770 ms`**, **4/4 assertions PASSED**, `0` Failed ([newman_cooldown_recovery_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_cooldown_recovery_report.html)).
* **Bukti:** [03 - Cool-down Recovery.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/03%20-%20Cool-down%20Recovery%20%28TC-QTA-04%20-%20Wait%2011-12s%29.png) & [newman_cooldown_recovery_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_cooldown_recovery_report.html).

#### 5. `TC-QTA-05` — Simulasi Kuota Habis (`403`) & Verifikasi *Quota Budget Guardian*
* **Kategori:** *Negative & Safety Mechanism Test*
* **Tujuan Spesifik:** Menguji kesiapan penanganan status **`HTTP 403 Forbidden`** (kondisi kuota bulanan habis / akun `frozen`) menggunakan *Postman Mock Server* serta membuktikan skrip **Quota Budget Guardian** menghentikan request lanjutan secara otomatis.
* **Sub-skenario yang Dijalankan:**
  * **`TC-QTA-05a` (Simulated Quota Exhausted):** `GET {{mock_base_url}}/countries/v5/names.common/Indonesia` (merujuk ke *Saved Example* `403 Quota Exceeded (Account Frozen)`).
  * **`TC-QTA-05b` (Guarded Follow-up Request):** `GET {{mock_base_url}}/countries/v5/codes.alpha_2/ID` — memiliki assertion kegagalan eksplisit jika sampai terkirim setelah `TC-QTA-05a` menerima `403`.
* **Hasil Aktual:**
  * **Postman Single Send:** `TC-QTA-05a` merespons **`403 Forbidden` (`1.07 s`, `953 B`, 4/4 PASSED)** dengan body `{"errors":[{"message":"Monthly request quota exceeded. Account is frozen until your next monthly billing anniversary.","code":"account.quota_exceeded"}]}` ([TC-QTA-05a.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-05a.png)). *(Catatan: pengujian kirim manual terpisah pada `TC-QTA-05b` tetap menampilkan respons Mock `200 OK` sesuai desain `Saved Example`-nya [TC-QTA-05b.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-05b.png), dan skenario proteksinya dibuktikan pada eksekusi berurutan Runner/Newman).*
  * **Eksekusi Folder `04 - Mock Quota 403 & Quota Guardian` (Berurutan):**
    * **Postman Collection Runner:** Hanya `TC-QTA-05a` yang tereksekusi (`403 Forbidden`, **`946 ms`**, `960 B`, **4/4 assertions PASSED**). `TC-QTA-05b` **berhasil dihentikan otomatis (tidak berjalan)** oleh Quota Budget Guardian ([04 - Mock Quota 403.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/04%20-%20Mock%20Quota%20403%20%26%20Quota%20Guardian%20%28TC-QTA-05%29.png)).
    * **Newman CLI:** `Total Requests = 1` (hanya `TC-QTA-05a`, `TC-QTA-05b` terhenti oleh `setNextRequest(null)`), **4/4 assertions PASSED**, `0` Failed, durasi `1982ms`, avg `1254ms` pada host *Postman Cloud Mock Server* ([newman_mock_quota_403_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_mock_quota_403_report.html)).

---

## Bab 4 — Rekap Perbandingan Hasil Eksekusi & Kepatuhan SLA

| Suite / Folder Uji | Postman Runner (Durasi / Avg Resp.) | Postman Runner (Assertions) | Newman CLI (Durasi / Avg Resp.) | Newman CLI (Assertions) | Kepatuhan SLA (`< 1000 ms`) & Bebas `5xx` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`01 - Functional Auth`** (`TC-QTA-01` & `02`) | `4s 647ms` / **`372 ms`** | **18 Passed / 0 Failed** | `4.5s` / **`448 ms`** | **18 Passed / 0 Failed** | **Memenuhi SLA** (`0` error `5xx`) |
| **`02 - Burst Rate Limit`** (`TC-QTA-03`, `30x`) | `10s 311ms` / **`265 ms`** | **30 Passed / 1 Failed** *(expected `429`)* | `9.3s` (`9.314 ms`) / **`249,77 ms`** | **30 Passed / 1 Failed** *(expected `429`)* | Rata-rata `< 1000 ms`, **`0` error `5xx`** |
| **`03 - Cool-down Recovery`** (`TC-QTA-04`) | `999ms` / **`687 ms`** | **4 Passed / 0 Failed** | `12.3s` *(+wait)* / **`770 ms`** | **4 Passed / 0 Failed** | **Memenuhi SLA** (`0` error `5xx`) |
| **`04 - Mock Quota 403`** (`TC-QTA-05`) | `1s 890ms` / **`946 ms`** | **4 Passed / 0 Failed** | `1982ms` / `1254 ms` *(Mock Cloud)* | **4 Passed / 0 Failed** | Target produksi tdk tersentuh; `0` `5xx` |

*Catatan SLA:* Seluruh request ke server produksi `https://api.restcountries.com/countries/v5` (baik fungsional, *cool-down*, maupun *burst*) mencatat rata-rata waktu respons jauh di bawah batas **1.000 ms** (`249,77 ms` s.d. `770 ms`), dan tidak ditemukan satupun status `5xx` di seluruh rangkaian pengujian.

---

## Bab 5 — Rangkuman Pelaporan Bug & Deviasi di Jira Software (*Bug Reporter*)

Sesuai tanggung jawab sebagai **Bug Reporter**, seluruh temuan deviasi dan status verifikasi modul dicatat secara terpusat di **Jira Software Cloud** pada project **`QA Testing Kelompok 4` (`SQA`)**:

| Issue Key | Tipe | Prioritas | Status Board | Ringkasan (*Summary*) | Label | Keterangan & Isi Tiket |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`SQA-3`** | `Bug` | `Medium` | `To Do` | `[TC-QTA-03][TC-QTA-04] Edge Cloudflare tidak memicu HTTP 429 Too Many Requests pada burst berurutan 30 request (delay 0 ms) dalam < 10 detik` | `api-deviation`, `auth-quota`, `rate-limit`, `rest-countries-v5`, `tc-qta-03`, `tc-qta-04` | Mencatat deviasi resmi API pihak ketiga beserta *Environment*, *Steps to Reproduce* bebas API key, *Expected vs Actual Result*, analisis sequential, dan lampiran bukti (`burst_rate_limit.json`, screenshot `02` & `03`). |
| **`SQA-4`** | `Task` | `Medium` | `Done` | `[QA][Modul 04 Auth & Quota] Verifikasi Eksekusi TC-QTA-01 s.d. TC-QTA-05 & Pemeriksaan Bebas Bug Critical/High` | `auth-quota`, `qa-verification`, `rest-countries-v5`, `sprint-1` | Mencatat kelulusan eksekusi seluruh test case `TC-QTA-01` s.d. `TC-QTA-05` serta verifikasi `0` bug `Critical`/`High` `Open` dan `0` respons `5xx`. |

* **Status Keselamatan Skrip Tim:** Terdapat **0 tiket bug berstatus `Critical` atau `High` yang masih `Open`** pada skrip tim. Tiket `SQA-3` ditandai label `api-deviation` sebagai catatan deviasi perilaku API pihak ketiga (bukan cacat pada skrip pengujian tim).
* **Bukti Visual Board Jira & Panduan:** [jira.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/jira.png) | [panduan_jira.md](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/jira/panduan_jira.md).

---

## Bab 6 — Kesimpulan, Pemenuhan *Exit Criteria*, dan Daftar Artefak

### 6.1 Kesimpulan Akhir

Pengujian **Modul `04 Auth & Quota`** pada REST Countries API v5 telah berjalan secara menyeluruh dan aman. Mekanisme autentikasi valid (`TC-QTA-01`), penolakan autentikasi tidak valid (`TC-QTA-02`), pemulihan pasca-beban (`TC-QTA-04`), dan proteksi penghentian otomatis saat kuota habis (`TC-QTA-05`) bekerja 100% sesuai ekspektasi. Sementara itu, ketidakterpicunya `HTTP 429 Too Many Requests` pada pengujian berurutan 30 request dalam `9,31 detik` (`TC-QTA-03`) telah dianalisis dan didokumentasikan secara transparan pada Jira **`SQA-3`** sebagai deviasi perilaku pihak ketiga tanpa melanggar batas kuota bulanan maupun menimbulkan respons `5xx`.

### 6.2 Verifikasi *Exit Criteria* Khusus Fransiskus

| Kriteria Keluar (*Exit Criteria*) | Status |
| :--- | :--- |
| **100% Test Case tereksekusi (`TC-QTA-01` s.d. `TC-QTA-05`)** di Postman Runner & Newman CLI | Terpenuhi (**5/5 kelompok TC** tereksekusi) |
| **Rata-rata waktu respons fungsional < 1000 ms** (delay `>= 600 ms`) & **0 respons `5xx`** | Terpenuhi (`372 ms` / `448 ms` fungsional; `0` error `5xx`) |
| **File `.json` Postman Collection & Environment** dengan `api_key` dikosongkan (`""`) | Terpenuhi (`api_key: ""`, no hardcoded key) |
| **Log `burst_rate_limit.json`** tersedia & bersih dari kebocoran API key | Terpenuhi (`<REDACTED_API_KEY>`) |
| **Dokumentasi Jira Software (`Steps to Reproduce`)** & **0 bug `Critical`/`High` `Open`** | Terpenuhi (`SQA-3` & `SQA-4` prioritas `Medium`) |
| **Dokumentasi Test Case tertulis (`Positive`/`Negative`/`Boundary`)** & bukti visual lengkap | Terpenuhi (dokumen laporan ini & folder `dokumentasi/`) |

### 6.3 Daftar Artefak & Bukti Pendukung (`dokumentasi/` & Pendukung)

1. **Artefak Postman & Konfigurasi:**
   * Collection JSON (`Folder 04 Auth & Quota`): [REST_Countries_v5_Auth_Quota.postman_collection.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/REST_Countries_v5_Auth_Quota.postman_collection.json)
   * Environment JSON (`api_key` kosong): [REST_Countries_v5_Auth_Quota.postman_environment.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/REST_Countries_v5_Auth_Quota.postman_environment.json)
   * Panduan Setup Postman: [postmant/panduan.md](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/postmant/panduan.md)
2. **Log Eksekusi Burst & Newman CLI Reports:**
   * Log Mentah Burst (`<REDACTED_API_KEY>`): [burst_rate_limit.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/burst_rate_limit.json)
   * Ringkasan Burst 30 Request: [burst_rate_limit_summary.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/burst_rate_limit_summary.json)
   * Newman HTML — Functional Auth: [newman_functional_auth_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_functional_auth_report.html)
   * Newman HTML — Burst Rate Limit: [newman_burst_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_burst_report.html)
   * Newman HTML — Cool-down Recovery: [newman_cooldown_recovery_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_cooldown_recovery_report.html)
   * Newman HTML — Mock Quota 403: [newman_mock_quota_403_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_mock_quota_403_report.html)
   * Panduan Newman CLI: [newman_cli/panduan.md](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/newman_cli/panduan.md)
3. **Bukti Visual (*Screenshots* Postman & Jira):**
   * Setup Awal: [persiapan.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/persiapan.png)
   * Single Request Details: [TC-QTA-01a.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-01a.png), [TC-QTA-01b.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-01b.png), [TC-QTA-02a.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-02a.png), [TC-QTA-02b.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-02b.png), [TC-QTA-05a.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-05a.png), [TC-QTA-05b.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/TC-QTA-05b.png)
   * Collection Runner Results: [01 - Functional Auth.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/01%20-%20Functional%20Auth%20%28TC-QTA-01%20%26%20TC-QTA-02%29.png), [02 - Burst Rate Limit.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/02%20-%20Burst%20Rate%20Limit%20%28TC-QTA-03%20-%20Isolated%2025-30x%2C%200ms%29.png), [03 - Cool-down Recovery.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/03%20-%20Cool-down%20Recovery%20%28TC-QTA-04%20-%20Wait%2011-12s%29.png), [04 - Mock Quota 403.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/04%20-%20Mock%20Quota%20403%20%26%20Quota%20Guardian%20%28TC-QTA-05%29.png)
   * Board Jira Software (`SQA`): [jira.png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/jira.png) | [panduan_jira.md](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/jira/panduan_jira.md)
