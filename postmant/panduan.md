# Panduan Penggunaan Postman — Modul `04 Auth & Quota`

**Pemilik Modul:** Fransiskus Desales Bayu Priatmoko (`20230801109`)  
**Peran:** API Tester & Bug Reporter — Auth, Rate Limit & Quota  
**Target API v5:** `https://api.restcountries.com/countries/v5`  
**Dokumentasi Resmi:** `https://restcountries.com/docs` & `https://restcountries.com/docs/countries`

---

## 1. Daftar File di Folder `postmant/`
1. [`REST_Countries_v5_Auth_Quota.postman_collection.json`](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/postmant/REST_Countries_v5_Auth_Quota.postman_collection.json)  
   Berisi folder siap pakai **`04 Auth & Quota`** dengan seluruh skenario **`TC-QTA-01` s.d. `TC-QTA-05`**, assertion `pm.test` (status HTTP, skema `data.objects` & `data.meta`, format error `errors[]`, bebas `5xx`, SLA `< 1000 ms`), skrip **Quota Budget Guardian**, serta *Saved Example* untuk **Postman Mock Server (`403`)**.
2. [`REST_Countries_v5_Auth_Quota.postman_environment.json`](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/postmant/REST_Countries_v5_Auth_Quota.postman_environment.json)  
   Berisi variabel environment (`base_url`, `api_key` bertipe `secret` dalam kondisi kosong, `invalid_api_key`, `mock_base_url`, dan pengaturan Quota Guardian / Cool-down).

---

## 2. Langkah 1 — Import ke Postman (v11+)
1. Buka aplikasi **Postman**.
2. Klik tombol **Import** (pojok kiri atas).
3. Pilih atau seret kedua file JSON di atas ke jendela Import:
   * `REST_Countries_v5_Auth_Quota.postman_collection.json`
   * `REST_Countries_v5_Auth_Quota.postman_environment.json`
4. Di pojok kanan atas Postman (dropdown **No Environment**), pilih environment:  
   **`REST Countries v5 - Auth & Quota (Free Tier)`**.

---

## 3. Langkah 2 — Mengisi API Key & Mengaktifkan Environment (`secret`)
1. Buka tab **Environments** → pilih **`REST Countries v5 - Auth & Quota (Free Tier)`**.
2. Pada versi Postman terbaru yang hanya memiliki satu kolom **`Value`** (tanpa `Initial Value` / `Current Value`):
   * Isi **API key Free tier** Anda langsung di kolom **`Value`** pada baris **`api_key`** (ikon gembok menandakan tipe `secret`).
   * **Penting sebelum dikumpulkan:** Saat seluruh pengujian selesai dan Anda mengekspor file Environment JSON, **kosongkan terlebih dahulu nilai `api_key`** sebelum menekan **Export** (atau buka file `.postman_environment.json` hasil ekspor dengan Notepad/VS Code lalu pastikan `"value": ""` untuk `api_key`) agar kunci tidak ikut tersebar. *(Atau Anda tetap bisa langsung mengumpulkan file `REST_Countries_v5_Auth_Quota.postman_environment.json` bawaan yang `api_key`-nya sudah kosong, setelah memperbarui `mock_base_url` jika perlu).*
3. Klik **Save** (`Ctrl+S`) atau biarkan tersimpan otomatis.
4. **Wajib aktifkan Environment:** Klik dropdown di pojok kanan atas (yang bertuliskan **`No Environment`**) lalu ganti menjadi **`REST Countries v5 - Auth & Quota (Free Tier)`** sebelum menjalankan pengujian.

> **Catatan:** Jika hanya ingin latihan mencoba konektivitas tanpa membakar kuota akun, Anda bisa sementara mengisi kolom `Value` dengan demo key resmi **`rc_live_demo`**. Namun untuk eksekusi dan bukti laporan resmi, gunakan **API key Free tier** aktif.

---

## 4. Langkah 3 — Urutan Eksekusi Skenario (`TC-QTA-01` s.d. `TC-QTA-05`)

> **Penting:** Jangan langsung klik *Run* pada root folder `04 Auth & Quota` sekaligus, karena `TC-QTA-03` (burst `0 ms`) harus dijalankan **terisolasi** dan `TC-QTA-05` menggunakan **Mock Server**. Jalankan per sub-folder sesuai urutan di bawah ini.

### Tahap A — Jalankan `01 - Functional Auth (TC-QTA-01 & TC-QTA-02)`
1. Klik titik tiga (`...`) pada sub-folder **`01 - Functional Auth (TC-QTA-01 & TC-QTA-02)`** → pilih **Run folder** (atau klik **Run** di Collection lalu centang **hanya** folder ini).
2. Atur konfigurasi **Collection Runner**:
   * **Iterations:** `1`
   * **Delay:** **`600` ms** *(wajib minimal `600 ms` sesuai aturan SLA & proteksi kuota)*
   * Centang **Persist responses for a session** (opsional, memudahkan melihat detail respons).
3. Klik **Run REST Countries API v5...**.
4. Pastikan seluruh request (`TC-QTA-01a`, `TC-QTA-01b`, `TC-QTA-02a`, `TC-QTA-02b`) **Passed** semua:
   * `TC-QTA-01a` (Bearer header) & `TC-QTA-01b` (`?api-key=...`) merespons `200 OK`, payload identik, SLA `< 1000 ms`, dan skema `data.objects` & `data.meta` valid.
   * `TC-QTA-02a` (tanpa key) & `TC-QTA-02b` (key salah) merespons `401 Unauthorized` dengan format `errors[].message` & `errors[].code`.
5. **Ambil screenshot** hasil Collection Runner ini sebagai bukti visual.

---

### Tahap B — Siapkan & Jalankan `04 - Mock Quota 403 & Quota Guardian (TC-QTA-05)`
Agar tidak membekukan API key riil, skenario kuota habis (`403`) memakai **Postman Mock Server**. *Saved Example* `403` sudah tertanam di dalam request `TC-QTA-05a`, jadi Anda tidak perlu mengetik respons JSON dari nol:

1. **Buat Postman Mock Server (1 kali saja):**
   * Pada layar **Deploy mock server** (bisa dibuka dari menu **Mock Servers → + Create**):
     * Pilih opsi **`Existing collection`** (bukan `Existing mock`).
     * Isi **Name** misalnya: `Mock Quota 403 - REST Countries`.
     * Pada kolom **Collection**, pilih **`REST Countries API v5 - Module 04 Auth & Quota`**.
     * Pada kolom **Environment**, pilih **`REST Countries v5 - Auth & Quota (Free Tier)`**.
     * Biarkan **`Simulate a fixed network delay`** di **`No delay`**.
     * Biarkan **`Save the mock server URL as an new environment variable`** **TIDAK dicentang** (karena kita sudah menyiapkan variabel `mock_base_url`).
     * Biarkan **`Make mock server private`** **TIDAK dicentang** agar bisa langsung dipanggil dari Collection Runner maupun Newman CLI tanpa header `x-api-key` Postman.
     * Klik tombol oranye **`Deploy`** di pojok kanan atas.
   * Setelah ter-deploy, salin **URL** Mock Server yang muncul (contoh: `https://...mock.desalespriatmoko-5000958.postman.dev` atau `https://...mock.pstmn.io`).
2. **Masukkan URL ke Environment:**
   * Buka Environment **`REST Countries v5 - Auth & Quota (Free Tier)`**.
   * Tempel Mock URL tersebut ke kolom **`Value`** pada variabel **`mock_base_url`** (**pastikan TIDAK ada garis miring `/` di paling belakang URL**).
   * Klik **Save**.
3. **Jalankan Pengujian:**
   * Buka **Collection Runner**, pilih **hanya sub-folder `04 - Mock Quota 403 & Quota Guardian (TC-QTA-05)`**.
   * Set **Iterations:** `1`, **Delay:** `600` ms.
   * Klik **Run**.
4. **Verifikasi Hasil (Bukti Auto-Stop Quota Guardian):**
   * **`TC-QTA-05a`** akan menerima status **`403 Forbidden`** dari Mock Server dan seluruh test **Passed**.
   * **`TC-QTA-05b` TIDAK AKAN DIJALANKAN** (hanya muncul 1 request yang tereksekusi, bukan 2) karena skrip **Quota Budget Guardian** di folder `04 Auth & Quota` otomatis memanggil `setNextRequest(null)` begitu mendeteksi HTTP `403`.
5. **Ambil screenshot** hasil Runner (yang menunjukkan `TC-QTA-05a` `403` PASS dan eksekusi langsung berhenti sebelum `TC-QTA-05b`).

---

### Tahap C — Jalankan `02 - Burst Rate Limit (TC-QTA-03)` *(Terisolasi)*
> **Peringatan Kuota:** Skenario ini mengirim `25–30` request cepat ke live API (~3% dari kuota bulanan `1.000`). Jalankan hanya saat siap mengambil bukti, jangan diulang-ulang tanpa perlu.

1. Buka **Postman Console** terlebih dahulu (`View` → `Show Postman Console` atau `Ctrl+Alt+C`) agar header `Retry-After` dan ringkasan `429` tercatat jelas.
2. Buka **Collection Runner**, centang **hanya sub-folder `02 - Burst Rate Limit (TC-QTA-03 - Isolated 25-30x, 0ms)`**.
3. Atur konfigurasi Runner:
   * **Iterations:** **`28`** (boleh antara `25` s.d. `30`)
   * **Delay:** **`0` ms** *(wajib `0 ms` agar melewati batas resmi `> 20 request per 10 detik`)*
4. Klik **Run** dan tunggu sampai selesai (`< 10 detik`).
5. **Verifikasi Hasil:**
   * Jika batas edge terpicu pada kondisi burst, sebagian request akan berubah menjadi **`429 Too Many Requests`**.
   * Namun pada pengujian berurutan (*sequential*) di Runner/Newman (`30` request dalam `~9–10 detik`), seluruh request bisa saja tetap mengembalikan **`200 OK`** (`429 = 0`) sehingga assertion akhir `Burst triggered HTTP 429...` berstatus `FAIL`. **Jangan panik** — hasil aktual ini sah dan langsung dicatat ke **Jira Software** sebagai temuan deviasi terhadap dokumentasi resmi (`/docs#rate-limiting`: *"> 20 requests per 10 seconds"*).
6. **Simpan Bukti Log `burst_rate_limit.json`:**
   * Di layar hasil Collection Runner, klik ikon **titik tiga (`...`)** di pojok kanan atas panel hasil (sebelah kanan tombol **Share**) → pilih **Export results**.
   * **Jika Postman GUI meminta akun berbayar (*Upgrade*) untuk `Export results`:** gunakan cara **100% gratis** lewat **Newman CLI** di folder `newman_cli\` (`.\run.cmd -Mode burst`), yang otomatis menghasilkan `burst_rate_limit.json`, `burst_rate_limit_summary.json`, dan `newman_burst_report.html` serta menyensor API key menjadi `<REDACTED_API_KEY>`.
   * **Cek keamanan file log:** Pastikan tidak ada API key asli yang tersisa terbuka di file JSON log.
7. **Ambil screenshot** hasil Collection Runner (hindari meng-capture Postman Console jika masih menampilkan `?api-key=...` asli).

---

### Tahap D — Jalankan `03 - Cool-down Recovery (TC-QTA-04)`
1. Setelah Tahap C selesai memicu `429`, **tunggu 11–12 detik** (melewati jendela pemulihan `10 detik` Cloudflare).
   * *Opsi otomatis:* Jika ingin Postman yang menunggu secara otomatis, ubah kolom **`Value`** variabel **`auto_cooldown_wait`** menjadi **`true`** di Environment (default `cooldown_wait_ms` adalah `11500` ms = 11,5 detik), lalu langsung jalankan segera setelah Tahap C.
2. Di **Collection Runner**, pilih **hanya sub-folder `03 - Cool-down Recovery (TC-QTA-04 - Wait 11-12s)`** (`Iterations: 1`).
3. Klik **Run**.
4. **Verifikasi Hasil:**
   * Status kembali **`200 OK`**, `SLA < 1000 ms`, payload `data.objects` & `data.meta` valid.
   * Buka **Postman Console** dan lihat log **`[TC-QTA-04] Catatan Header Retry-After...`**:
     * Catat nilai `Retry-After` jika tersedia.
     * Jika tertulis `NOT_PRESENT` atau `NOT_RECORDED` (karena `429` tidak muncul atau Cloudflare edge tidak menyertakan header `Retry-After`), catat temuan tersebut sebagai observasi/deviasi di **Jira Software**.
5. **Ambil screenshot** hasil Runner *(pastikan di Console tidak ada baris `?api-key=...` milik Anda yang ikut ter-capture)*.

---

## 5. Langkah 4 — Menjalankan via Newman CLI (untuk Newman HTML Report & Ekspor JSON Gratis)
Untuk menghasilkan **Newman HTML report** dan **`burst_rate_limit.json`** secara gratis, Anda sudah memiliki skrip otomatis di folder [`newman_cli/`](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/newman_cli/panduan.md):

1. **Cara termudah (pakai skrip helper yang otomatis menyensor API key):**
   ```powershell
   cd "c:\Users\Desales\Perkuliahan\semester 7\sqa\UAS\newman_cli"
   .\run.cmd -Mode functional
   .\run.cmd -Mode mock -MockUrl "TEMPEL_URL_MOCK_SERVER_ANDA"
   .\run.cmd -Mode burst -Iterations 30
   .\run.cmd -Mode cooldown
   ```
   Semua hasil HTML dan JSON (`burst_rate_limit.json` + `burst_rate_limit_summary.json`) tersimpan di `newman_cli\output\`.

2. **Atau bila menjalankan `newman.cmd` secara manual dari folder `postmant`** *(gunakan `newman.cmd` di PowerShell Windows agar tidak terblokir ExecutionPolicy)*:
   ```powershell
   newman.cmd run "REST_Countries_v5_Auth_Quota.postman_collection.json" `
     -e "REST_Countries_v5_Auth_Quota.postman_environment.json" `
     --folder "01 - Functional Auth (TC-QTA-01 & TC-QTA-02)" `
     --env-var "api_key=TEMPEL_API_KEY_FREE_TIER_ANDA" `
     --delay-request 600 `
     -r cli,htmlextra `
     --reporter-htmlextra-export "newman_functional_auth_report.html"
   ```
   *(Jangan gabungkan folder `02 - Burst Rate Limit` dengan run fungsional biasa; untuk Mock `TC-QTA-05`, ganti `--folder` ke `"04 - Mock Quota 403 & Quota Guardian (TC-QTA-05)"` dan tambahkan `--env-var "mock_base_url=URL_MOCK_SERVER_ANDA"`).*

---

## 6. Penggabungan ke Master Collection Tim & Pelaporan Jira
1. **Menggabungkan ke Collection Tim (Fase 0 Aqla):**
   * Import Master Collection tim ke Postman.
   * Klik kanan / seret folder **`04 Auth & Quota`** dari Collection modul ini ke dalam Master Collection tim (atau ekspor ulang setelah digabung).
2. **Pelaporan Bug/Deviasi di Jira Software (*Bug Reporter*):**
   * Catat seluruh temuan deviasi perilaku aktual API vs dokumentasi resmi, termasuk:
     * Hasil `TC-QTA-03`: **30 request berurutan (`0 ms` delay) dalam `9,31 detik` seluruhnya merespons `200 OK`** (belum memicu `429 Too Many Requests` dan `Retry-After` tidak tersedia, berbeda dari dokumentasi `/docs#rate-limiting` *"> 20 requests per 10 seconds"*).
     * Temuan bug/deviasi lain dari modul rekan tim (`GEO` & `LIM`) jika ada.
   * Gunakan format terstruktur: **Summary**, **Environment**, **Steps to Reproduce**, **Expected Result**, **Actual Result**, dan **Severity/Priority**.
   * **Jangan pernah menempelkan API key aktif** di deskripsi maupun screenshot tiket Jira.

---

## 7. Checklist Kebersihan & Keamanan Sebelum Dikumpulkan
- [ ] File `REST_Countries_v5_Auth_Quota.postman_environment.json` yang dikumpulkan memiliki nilai `"value": ""` untuk **`api_key`** (sudah dikosongkan sebelum ekspor / dicek di file JSON).
- [ ] Tidak ada API key riil yang ter-*hardcode* atau bocor di Collection JSON, `burst_rate_limit.json`, laporan HTML Newman, screenshot (terutama tampilan Postman Console `?api-key=...`), maupun tiket Jira.
- [ ] Rasio gagal `4xx` pada akun Free tetap aman di bawah **15%** (`< 150 request` gagal per bulan) agar akun tidak berstatus `disabled`.
- [ ] Seluruh bukti terkumpul: Collection JSON (`04 Auth & Quota`), Environment JSON (key dikosongkan), `burst_rate_limit.json` (dari `newman_cli\output\`), screenshot Collection Runner, Newman HTML report, dokumentasi Test Case (*Positive/Negative/Boundary*), dan rangkuman tiket Jira.
