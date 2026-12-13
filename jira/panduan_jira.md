# Panduan Pengisian Jira Software — Modul `04 Auth & Quota` (*Bug Reporter*)

**Pelapor (*Reporter*):** Fransiskus Desales Bayu Priatmoko (`20230801109`)  
**Peran:** API Tester & Bug Reporter — Auth, Rate Limit & Quota  
**Target Proyek:** Boundary & Parameter Testing pada REST Countries API v5 (`https://api.restcountries.com/countries/v5`)  
**Dokumentasi Pembanding:** `https://restcountries.com/docs` & `https://restcountries.com/docs/countries`

---

## 1. Persiapan Proyek & Kolom di Jira Software
Jika project/board Jira tim belum dibuat, buat atau buka project Jira dengan konfigurasi sederhana:
* **Project Name:** `REST Countries API v5 - QA Testing` (atau nama proyek Jira kelompok Anda)
* **Issue Types yang dipakai:** `Bug` (untuk deviasi API pihak ketiga / bug skrip tim) dan `Task` (opsional untuk pelacakan verifikasi modul)
* **Aturan Keamanan Wajib:** **JANGAN PERNAH** menempelkan API key asli (`rc_live_...`) di kolom *Description*, *Steps to Reproduce*, maupun screenshot lampiran Jira. Selalu ganti dengan `<API_KEY_FREE_TIER>`.

---

## 2. Tiket #1 — Temuan Deviasi Aktual `TC-QTA-03` & `TC-QTA-04` *(SIAP COPY-PASTE)*

Tiket ini mencatat perbedaan antara dokumentasi resmi (`> 20 requests per 10 seconds -> 429 Too Many Requests`) dengan hasil uji aktual Anda (`30` request berurutan dengan `0 ms` delay dalam `9,31 detik` tetap mengembalikan `200 OK` semua tanpa `429` dan tanpa `Retry-After`).

### Field Isian Jira

* **Issue Type:** `Bug`
* **Summary:**
  ```text
  [TC-QTA-03][TC-QTA-04] Edge Cloudflare tidak memicu HTTP 429 Too Many Requests pada burst berurutan 30 request (delay 0 ms) dalam < 10 detik
  ```
* **Priority / Severity:** `Medium` *(Catatan: ini deviasi perilaku API pihak ketiga / pola eksekusi sequential terhadap dokumentasi resmi, bukan bug Critical/High pada skrip tim)*
* **Labels:** `rest-countries-v5`, `tc-qta-03`, `tc-qta-04`, `rate-limit`, `api-deviation`, `auth-quota`
* **Environment:**
  ```text
  API Base URL: https://api.restcountries.com/countries/v5
  Docs Reference: https://restcountries.com/docs#rate-limiting
  Tools: Postman v11+ (Collection Runner) & Newman CLI v6.2.3
  Account Plan: Free Tier (1.000 requests/bulan)
  Edge POP: Cloudflare SIN (cfRay: a6955d5a98f2f93b-SIN s.d. a6955d91eceff93b-SIN)
  ```

### Description *(Copy-Paste Langsung ke Kolom Description Jira)*

```markdown
### Ringkasan Masalah (Summary of Deviation)
Berdasarkan dokumentasi resmi REST Countries API v5 (`/docs#rate-limiting`), traffic di atas **20 requests per 10 seconds** seharusnya ditolak oleh Cloudflare edge dengan status **HTTP 429 Too Many Requests**. Namun pada pengujian terisolasi **TC-QTA-03** sebanyak 30 request berurutan dengan delay `0 ms` yang selesai dalam **9,31 detik (< 10 detik)**, seluruh 30 request tetap mengembalikan **200 OK** tanpa memicu status **429** dan tanpa header `Retry-After`.

### Steps to Reproduce
1. Siapkan request GET ke endpoint ringan:
   `GET https://api.restcountries.com/countries/v5/codes.alpha_2/ID?response_fields=names.common,codes.alpha_2`
2. Tambahkan header autentikasi valid Free tier:
   `Authorization: Bearer <API_KEY_FREE_TIER>`
3. Jalankan folder terisolasi **02 - Burst Rate Limit (TC-QTA-03 - Isolated 25-30x, 0ms)** melalui:
   - **Newman CLI:** `newman.cmd run ... -n 30` (default delay `0 ms`)
   - **Postman Collection Runner:** Iterations = `30`, Delay = `0 ms`, Run type = `Functional`
4. Amati seluruh status HTTP, total durasi eksekusi, dan response header (`Retry-After`) pada ke-30 request.
5. Lanjutkan dengan jeda 11–12 detik lalu jalankan **TC-QTA-04 - Cool-down Recovery**.

### Expected Result
- Setelah melewati batas > 20 request dalam jendela waktu < 10 detik, edge Cloudflare merespons **HTTP 429 Too Many Requests** (tanpa error `5xx`).
- Header `Retry-After` (jika tersedia) dapat dicatat dari respons `429`, lalu API kembali normal **200 OK** pada **TC-QTA-04**.

### Actual Result
- **Eksekusi Newman CLI** (2026-12-13 20:37:36.561 s.d. 20:37:45.875 +07:00):
  - Total request: `30`
  - Total durasi: **9.314 ms (9,31 detik)** — berada di bawah jendela 10 detik
  - Rata-rata waktu respons: **249,77 ms**
  - Status HTTP: **200 OK = 30**, **429 = 0**, **5xx = 0**
  - Header `Retry-After`: **null** (tidak muncul karena `429` tidak terpicu)
  - Assertion akhir `TC-QTA-03: Burst triggered HTTP 429...` gagal: `AssertionError: expected +0 to be above +0`
- **Eksekusi Postman Collection Runner:**
  - 30 iterasi selesai dalam **10s 311ms** (rata-rata `265 ms`), seluruhnya **200 OK** (`429 = 0`).
- **TC-QTA-04 (Cool-down Recovery):**
  - Tetap merespons **200 OK** (`687 ms` di Runner; `770 ms` di Newman), valid payload `data.objects` & `data.meta`, bebas `5xx`, dengan catatan Console `Retry-After: NOT_RECORDED`.

### Analisis Singkat
Pengiriman secara *sequential* (berurutan satu per satu) melalui Runner mode Functional dan Newman CLI memiliki jeda alami round-trip jaringan (`~250 ms/request`, `~3–3,2 req/detik`), sehingga meskipun 30 request selesai dalam 9,31 detik, threshold edge Cloudflare pada kondisi aktual tidak terpicu oleh pola sequential `0 ms` ini (kemungkinan memerlukan pengiriman *concurrent/parallel* atau konfigurasi threshold aktual berbeda dari dokumentasi).

### Dampak & Rekomendasi
- **Dampak:** Klien atau skrip otomasi sequential yang mengirim hingga 30 request dalam < 10 detik tidak menerima sinyal throttling `429` maupun header `Retry-After`.
- **Rekomendasi:** Klarifikasi/dokumentasikan apakah batas 20 req/10s berlaku khusus untuk traffic konkuren atau per POP edge tertentu, serta apakah header `Retry-After` dijamin pada respons `429`.

### Lampiran Bukti (Attachments)
- `burst_rate_limit.json` (API key sudah disensor menjadi `<REDACTED_API_KEY>`)
- `burst_rate_limit_summary.json`
- `newman_burst_report.html`
- `02 - Burst Rate Limit (TC-QTA-03 - Isolated 25-30x, 0ms).png`
- `03 - Cool-down Recovery (TC-QTA-04 - Wait 11-12s).png`
```

* **Status setelah dibuat:** `Open` / `Reported` *(atau `In Review` — tandai sebagai `Third-Party API Deviation`, bukan bug terbuka pada skrip tim).*

---

## 3. Tiket #2 (Opsional — Task QA Verifikasi Kelengkapan Modul `04 Auth & Quota`)
Jika Anda juga ingin mencatat rangkuman status eksekusi modul Anda di board Jira agar terlihat lengkap seluruhnya (`TC-QTA-01` s.d. `TC-QTA-05` + status bebas bug skrip tim *Critical*/*High*):

* **Issue Type:** `Task`
* **Summary:**
  ```text
  [QA][Modul 04 Auth & Quota] Verifikasi Eksekusi TC-QTA-01 s.d. TC-QTA-05 & Pemeriksaan Bebas Bug Critical/High
  ```
* **Priority:** `Medium`
* **Status:** `Done`
* **Description *(Copy-Paste)*:**
  ```markdown
  ### Ringkasan Verifikasi Modul 04 Auth & Quota
  Seluruh skenario pengujian modul **04 Auth & Quota** milik Fransiskus Desales Bayu Priatmoko (`20230801109`) telah dieksekusi via Postman Collection Runner dan Newman CLI dengan hasil:

  - **TC-QTA-01 (Valid Auth: Bearer vs Query `?api-key=`):** PASSED (`200 OK`, payload `data.objects` & `data.meta` konsisten).
  - **TC-QTA-02 (Negative Auth: Tanpa Key & Key Salah):** PASSED (`401 Unauthorized`, `general.auth_key_missing` & `general.auth_key_not_found`).
  - **TC-QTA-01 & 02 Suite:** 18/18 assertions PASSED (Runner avg `264 ms`; Newman avg `448 ms`, SLA `< 1000 ms`).
  - **TC-QTA-03 (Burst Rate Limit 30x, 0 ms):** Dieksekusi dalam 9,31 detik (Newman); seluruh 30 request kembali `200 OK` tanpa `5xx` (deviasi dicatat pada Tiket #1).
  - **TC-QTA-04 (Cool-down Recovery 11–12s):** PASSED 4/4 (`200 OK`, Runner `687 ms` / Newman `770 ms`).
  - **TC-QTA-05 (Mock Quota 403 & Quota Guardian):** PASSED 4/4 (Mock `403 Forbidden`, request lanjutan `TC-QTA-05b` terhenti otomatis oleh Quota Budget Guardian).

  ### Pemeriksaan Kriteria Keluar (Exit Criteria)
  - Tidak ada respons `5xx` (Internal Server Error) pada seluruh eksekusi.
  - Tidak ada bug berstatus **Critical** atau **High** yang masih **Open** pada skrip tim modul 04.
  - Seluruh artefak Postman JSON dan log Newman sudah bersih dari kebocoran API key.
  ```

---

## 4. Template Kosong Siap Copy-Paste untuk Temuan Rekan Tim (`GEO` / `LIM`)
Sebagai satu-satunya **Bug Reporter** di tim, jika rekan Anda (`Aqla`, `Faiz`, `Ananda`, atau `Zhafir`) menemukan deviasi API pihak ketiga atau bug skrip, gunakan template ini untuk mencatatnya di Jira:

```markdown
**Summary:** [<KODE_TC>] <Deskripsi singkat masalah/deviasi>
**Issue Type:** Bug
**Priority:** <Low / Medium / High / Critical>
**Environment:** https://api.restcountries.com/countries/v5 | Postman v11+ / Newman CLI

### Steps to Reproduce
1. Kirim request: `GET <ENDPOINT_LENGKAP_TANPA_API_KEY_ASLI>`
2. Gunakan header: `Authorization: Bearer <API_KEY_FREE_TIER>`
3. Jalankan skenario melalui Postman Collection Runner / Newman CLI.

### Expected Result
<Perilaku yang diharapkan menurut dokumentasi resmi https://restcountries.com/docs/countries>

### Actual Result
<Respons aktual yang diterima: status HTTP, cuplikan body JSON, atau pesan error assertion>

### Attachments
<Lampirkan screenshot Postman Runner / laporan Newman HTML yang bebas API key>
```

---

## 5. Checklist Bukti Jira untuk Dikumpulkan ke `dokumentasi/`
Setelah Anda memasukkan tiket di atas ke Jira Software:
1. Ambil **screenshot halaman Issues / Board Jira** yang memperlihatkan:
   * Tiket deviasi `[TC-QTA-03][TC-QTA-04]` sudah tercatat rapi dengan *Steps to Reproduce*.
   * Daftar/filter bug pada skrip tim berstatus *Critical* / *High* yang masih *Open* = **0 (kosong)**.
2. Simpan screenshot tersebut ke folder `dokumentasi/` (misalnya `jira_tickets.png`).
3. Jika sudah selesai, beri tahu saya agar bagian **2F** dan **Bagian 4 (baris 77)** di [`list pekerjaan.md`](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/list%20pekerjaan.md#L49-L77) bisa saya centang **`[x]`**.
