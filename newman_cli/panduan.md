# Panduan Penggunaan Newman CLI — Modul `04 Auth & Quota`

**Pemilik Modul:** Fransiskus Desales Bayu Priatmoko (`20230801109`)
**Peran:** API Tester & Bug Reporter — Auth, Rate Limit & Quota
**Sumber Collection & Environment:** Folder [postmant/](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/postmant/REST_Countries_v5_Auth_Quota.postman_collection.json)

---

## 1. Isi Folder `newman_cli/`

1. [run_auth_quota_newman.ps1](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/newman_cli/run_auth_quota_newman.ps1) — Skrip PowerShell siap pakai untuk menjalankan pengujian via **Newman CLI**, menghasilkan **Newman HTML report** (`htmlextra`) serta **`burst_rate_limit.json`** gratis tanpa akun Postman berbayar, dan **menyensor otomatis (`<REDACTED_API_KEY>`)** seluruh API key di dalam file output.
2. [run.cmd](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/newman_cli/run.cmd) — Launcher cepat agar skrip PowerShell tetap bisa dijalankan langsung tanpa terblokir aturan *ExecutionPolicy* Windows.
3. [panduan.md](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/newman_cli/panduan.md) *(dokumen ini)*.
4. Folder `output/` *(terbuat otomatis saat skrip dijalankan)* untuk menyimpan hasil `.json` dan `.html`.

---

## 2. Verifikasi Instalasi Node.js & Newman CLI

Node.js LTS (`v26.15.0`), `newman`, dan `newman-reporter-htmlextra` sudah terpasang. Jika membuka **PowerShell baru**, Anda dapat memverifikasinya dengan:

```powershell
node -v
npm.cmd -v
newman.cmd -v
```

*(Di Windows PowerShell, gunakan `newman.cmd` / `npm.cmd` agar tidak terblokir ExecutionPolicy untuk file `.ps1` bawaan npm).*

---

## 3. Cara Paling Mudah (Pakai Skrip Helper)

Buka PowerShell di folder `newman_cli`:

```powershell
cd "c:\Users\Desales\Perkuliahan\semester 7\sqa\UAS\newman_cli"
```

### A. Jalankan Mode Interaktif

```powershell
.\run.cmd
```

Lalu pilih mode yang diinginkan (`1` s.d. `4`). Saat diminta API key, tempel key Free tier Anda (input disembunyikan dan tidak disimpan ke file).

### B. Atau Jalankan Langsung per Skenario

1. **Functional Auth (`TC-QTA-01` & `TC-QTA-02`, delay `600 ms`):**

   ```powershell
   .\run_auth_quota_newman.ps1 -Mode functional
   .\run.cmd -Mode functional
   ```

   Output: `output\newman_functional_auth_report.html`
2. **Mock Quota `403` & Quota Guardian (`TC-QTA-05`):**

   ```powershell
   .\run_auth_quota_newman.ps1 -Mode mock -MockUrl "https://URL_MOCK_ANDA.mock.pstmn.io"
   .\run.cmd -Mode mock -MockUrl "https://URL_MOCK_ANDA.mock.pstmn.io"
   ```

   Output: `output\newman_mock_quota_403_report.html`*(Pastikan di output terlihat hanya `TC-QTA-05a` yang tereksekusi dengan `403` dan `TC-QTA-05b` tidak dijalankan karena dihentikan oleh Quota Guardian).*
3. **Burst Rate Limit (`TC-QTA-03` — Terisolasi `30x`, delay `0 ms`):**

   ```powershell
   .\run_auth_quota_newman.ps1 -Mode burst -Iterations 30
   .\run.cmd -Mode burst -Iterations 30
   ```

   Output:

   * `output\burst_rate_limit.json` *(API key sudah disensor otomatis menjadi `<REDACTED_API_KEY>`)*
   * `output\newman_burst_report.html`

   > **Catatan jika 30 request cepat tetap `200 OK` semua (tidak muncul `429`):**
   >
   > 1. Coba jalankan tepat di awal kelipatan 10 detik (detik `:00`, `:10`, `:20`, `:30`, `:40`, `:50`).
   > 2. Jika seluruh 30 request dalam `< 10 detik` tetap `200 OK`, simpan tetap `output\burst_rate_limit.json` tersebut sebagai bukti uji aktual dan **laporkan ke Jira Software sebagai temuan deviasi** terhadap dokumentasi resmi (`/docs#rate-limiting` menyatakan `> 20 req / 10 detik` menghasilkan `429`).
   >
4. **Cool-down Recovery (`TC-QTA-04` — Tunggu otomatis `11,5 detik`):**
   Jalankan segera setelah `burst`:

   ```powershell
   .\run_auth_quota_newman.ps1 -Mode cooldown
   .\run.cmd -Mode cooldown
   ```

   Output: `output\newman_cooldown_recovery_report.html`
   *(Catatan: Newman berjalan terpisah per proses sehingga tidak membawa variabel memori `last_429_retry_after` dari run sebelumnya; cek header `Retry-After` pada `output\burst_rate_limit.json` jika terjadi `429`).*

---

## 4. Jika Ingin Menjalankan Perintah `newman` Manual (Tanpa Skrip Helper)

Jalankan dari folder `newman_cli`:

```powershell
# 1. Ekspor burst_rate_limit.json (TC-QTA-03) — default delay Newman sudah 0 ms
newman.cmd run "..\postmant\REST_Countries_v5_Auth_Quota.postman_collection.json" `
  -e "..\postmant\REST_Countries_v5_Auth_Quota.postman_environment.json" `
  --folder "02 - Burst Rate Limit (TC-QTA-03 - Isolated 25-30x, 0ms)" `
  --env-var "api_key=TEMPEL_API_KEY_ANDA" `
  -n 30 `
  -r cli,json `
  --reporter-json-export "output\burst_rate_limit.json"
```

```powershell
# 2. Buat Newman HTML Report untuk Functional Auth (TC-QTA-01 & TC-QTA-02)
newman.cmd run "..\postmant\REST_Countries_v5_Auth_Quota.postman_collection.json" `
  -e "..\postmant\REST_Countries_v5_Auth_Quota.postman_environment.json" `
  --folder "01 - Functional Auth (TC-QTA-01 & TC-QTA-02)" `
  --env-var "api_key=TEMPEL_API_KEY_ANDA" `
  --delay-request 600 `
  -r cli,htmlextra `
  --reporter-htmlextra-export "output\newman_functional_auth_report.html"
```

> **Peringatan Keamanan:** Jika memakai perintah `newman` manual di atas, buka file `output\burst_rate_limit.json` atau HTML report dengan text editor dan **pastikan API key asli diganti dengan `<REDACTED_API_KEY>`** sebelum file dikumpulkan ke tim atau Git.

---

## 5. Catatan Proteksi Kuota & ExecutionPolicy Windows

* Jika PowerShell menolak menjalankan `.ps1` karena ExecutionPolicy, jalankan perintah ini di sesi PowerShell Anda:
  ```powershell
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
  ```
* Jangan menjalankan mode `burst` dan `functional` berulang-ulang tanpa perlu: jaga total failed `4xx` di bawah **15%** (`< 150` request/bulan) agar akun Free tidak berstatus `disabled`.
