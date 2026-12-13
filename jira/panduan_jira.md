# Panduan Pengisian Jira Software — Modul `04 Auth & Quota` (*Bug Reporter*)

**Pelapor (*Reporter*):** Fransiskus Desales Bayu Priatmoko (`20230801109`)  
**Peran:** API Tester & Bug Reporter — Auth, Rate Limit & Quota  
**Target Proyek:** Boundary & Parameter Testing pada REST Countries API v5 (`https://api.restcountries.com/countries/v5`)  
**Dokumentasi Pembanding:** `https://restcountries.com/docs` & `https://restcountries.com/docs/countries`

---

## 1. Langkah Pengisian di Jira Cloud (`QA Testing Kelompok 4` / `SQA`)
Sesuai tampilan jendela **`+ Create`** di board **QA Testing Kelompok 4 (`SQA`)** milik Anda:

1. **Ubah tipe work item terlebih dahulu (PENTING):**  
   Di bagian paling atas form yang sekarang bertuliskan **`SQA | ⚡ Epic`**, klik **`⚡ Epic`** lalu ganti menjadi **`Bug`** (ikon merah) untuk Tiket #1, atau **`Task`** untuk Tiket #2. *(Jangan biarkan tetap `Epic`).*
2. **Isi Summary:**  
   Klik kolom **`Add work item summary`**, lalu salin-tempel teks **Summary** di bawah.
3. **Isi Description:**  
   Klik kolom **`Add a description or type / for actions and Rovo`**, lalu salin-tempel seluruh isi blok **Description** di bawah (format Markdown akan otomatis rapi di Jira Cloud).
4. **Isi Labels & Field Pendukung di Baris Bawah Modal:**
   * Klik tombol **`Labels`**, lalu tambahkan label satu per satu (tekan Enter tiap label).
   * **`Automatic`** (Assignee) boleh dibiarkan atau pilih nama Anda (**Fransiskus Desales**).
   * **`Parent`**, **`Team`**, **`Due date`** boleh dikosongkan jika belum diperlukan.
5. **Klik tombol biru `Create`**.
6. **Lampirkan File Bukti & Atur Priority/Status (Setelah Tiket Dibuat):**
   * Karena form cepat `+ Create` belum menampilkan kolom lampiran/Priority, **klik kartu tiket yang baru muncul di Board** (misalnya `SQA-1`).
   * Di halaman detail tiket:
     * Klik tombol **`+ Add` / ikon penjepit kertas (`Attach`)** atau *drag-and-drop* file bukti dari folder [`dokumentasi/`](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/) sesuai daftar lampiran tiap tiket di bawah.
     * Jika kolom **`Priority`** tersedia di panel kanan, ubah menjadi **`Medium`**.
     * Atur status: Tiket #1 (`Bug`) biarkan **`To Do` / `In Review`** (menandakan deviasi resmi pihak ketiga yang tercatat), sedangkan Tiket #2 (`Task` opsional) ubah ke **`Done`**.

> **Aturan Keamanan Wajib:** **JANGAN PERNAH** menempelkan API key asli (`rc_live_...`) di *Description* maupun screenshot lampiran Jira. Selalu gunakan `<API_KEY_FREE_TIER>`.

---

## 2. Tiket #1 — Temuan Deviasi Aktual `TC-QTA-03` & `TC-QTA-04` *(SIAP COPY-PASTE)*

Tiket ini mencatat perbedaan antara dokumentasi resmi (`> 20 requests per 10 seconds -> 429 Too Many Requests`) dengan hasil uji aktual Anda (`30` request berurutan dengan `0 ms` delay dalam `9,31 detik` tetap mengembalikan `200 OK` semua tanpa `429` dan tanpa `Retry-After`).

### Field Isian Jira

* **Work Type (ganti dari `Epic`):** `Bug`
* **Summary (tempel ke `Add work item summary`):**
  ```text
  [TC-QTA-03][TC-QTA-04] Edge Cloudflare tidak memicu HTTP 429 Too Many Requests pada burst berurutan 30 request (delay 0 ms) dalam < 10 detik
  ```
* **Labels (copy satu per satu di bawah ini, lalu tekan `Enter` setiap selesai menempel 1 label):**

```text
rest-countries-v5
```

```text
tc-qta-03
```

```text
tc-qta-04
```

```text
rate-limit
```

```text
api-deviation
```

```text
auth-quota
```
* **Priority (di halaman detail setelah Create):** `Medium`
* **File yang Wajib Dilampirkan dari `dokumentasi/` (setelah Create, buka tiket → Attach):**
  1. [02 - Burst Rate Limit (TC-QTA-03 - Isolated 25-30x, 0ms).png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/02%20-%20Burst%20Rate%20Limit%20%28TC-QTA-03%20-%20Isolated%2025-30x%2C%200ms%29.png) *(bukti visual Runner 30 iterasi `200 OK`)*
  2. [03 - Cool-down Recovery (TC-QTA-04 - Wait 11-12s).png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/03%20-%20Cool-down%20Recovery%20%28TC-QTA-04%20-%20Wait%2011-12s%29.png) *(bukti Recovery `200 OK` & Console `Retry-After: NOT_RECORDED`)*
  3. [burst_rate_limit_summary.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/burst_rate_limit_summary.json) *(ringkasan 30 request dalam `9,31 detik` yang mudah dibaca)*
  4. [burst_rate_limit.json](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/burst_rate_limit.json) *(log mentah Newman resmi — API key sudah disensor `<REDACTED_API_KEY>`)*
  5. [newman_burst_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_burst_report.html) *(laporan visual Newman — opsional/pendukung)*
* *(Catatan Environment sudah saya masukkan langsung ke dalam teks Description di bawah karena form cepat tidak punya kolom Environment terpisah).*

### Description *(Copy-Paste Langsung ke Kolom `Add a description...`)*

```markdown
### Ringkasan Masalah (Summary of Deviation)
Berdasarkan dokumentasi resmi REST Countries API v5 (`/docs#rate-limiting`), traffic di atas **20 requests per 10 seconds** seharusnya ditolak oleh Cloudflare edge dengan status **HTTP 429 Too Many Requests**. Namun pada pengujian terisolasi **TC-QTA-03** sebanyak 30 request berurutan dengan delay `0 ms` yang selesai dalam **9,31 detik (< 10 detik)**, seluruh 30 request tetap mengembalikan **200 OK** tanpa memicu status **429** dan tanpa header `Retry-After`.

### Environment Pengujian
- **API Base URL:** `https://api.restcountries.com/countries/v5`
- **Docs Reference:** `https://restcountries.com/docs#rate-limiting`
- **Tools:** Postman v11+ (Collection Runner) & Newman CLI v6.2.3
- **Account Plan:** Free Tier (1.000 requests/bulan)
- **Edge POP:** Cloudflare SIN (`cfRay`: `a6955d5a98f2f93b-SIN` s.d. `a6955d91eceff93b-SIN`)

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

* **Status setelah dibuat (di Board atau di dalam detail tiket `SQA-1`):** Biarkan di **`To Do`** atau geser ke **`In Progress`** / **`In Review`** *(tidak ada kolom Status di pop-up `+ Create`; status diatur setelah tiket terbuat. Catatan `Third-Party API Deviation` sudah terwakili oleh label `api-deviation` dan isi Description).*

---

## 3. Tiket #2 (Opsional — Task QA Verifikasi Kelengkapan Modul `04 Auth & Quota`)
Jika Anda juga ingin mencatat rangkuman status eksekusi modul Anda di board Jira agar terlihat lengkap seluruhnya (`TC-QTA-01` s.d. `TC-QTA-05` + status bebas bug skrip tim *Critical*/*High*):

* **Work Type (ganti dari `Epic`):** `Task`
* **Summary (tempel ke `Add work item summary`):**
  ```text
  [QA][Modul 04 Auth & Quota] Verifikasi Eksekusi TC-QTA-01 s.d. TC-QTA-05 & Pemeriksaan Bebas Bug Critical/High
  ```
* **Labels (copy satu per satu di bawah ini, lalu tekan `Enter` setiap selesai menempel 1 label):**

```text
rest-countries-v5
```

```text
qa-verification
```

```text
auth-quota
```

```text
sprint-1
```

* **Priority:** `Medium`
* **File yang Dapat Dilampirkan dari `dokumentasi/` (setelah Create, buka tiket → Attach):**
  1. [01 - Functional Auth (TC-QTA-01 & TC-QTA-02).png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/01%20-%20Functional%20Auth%20%28TC-QTA-01%20%26%20TC-QTA-02%29.png)
  2. [04 - Mock Quota 403 & Quota Guardian (TC-QTA-05).png](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/04%20-%20Mock%20Quota%20403%20%26%20Quota%20Guardian%20%28TC-QTA-05%29.png)
  3. [newman_functional_auth_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_functional_auth_report.html)
  4. [newman_mock_quota_403_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_mock_quota_403_report.html)
  5. [newman_cooldown_recovery_report.html](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/dokumentasi/newman_cooldown_recovery_report.html)

### Description *(Copy-Paste Langsung ke Kolom `Add a description...`)*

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

* **Status setelah dibuat (di Board atau di dalam detail tiket `SQA-2`):** Ubah dari **`To Do`** ke **`Done`** *(tidak ada kolom Status di pop-up `+ Create`; setelah tiket terbuat, geser kartu di Board ke kolom `Done` atau klik dropdown `To Do v` di dalam detail tiket).*

---

## 4. Template Kosong Siap Copy-Paste untuk Temuan Rekan Tim (`GEO` / `LIM`)
Sebagai satu-satunya **Bug Reporter** di tim, jika rekan Anda (`Aqla`, `Faiz`, `Ananda`, atau `Zhafir`) menemukan deviasi API pihak ketiga atau bug skrip, gunakan format yang sama di form `+ Create` Jira:

* **Work Type:** `Bug`
* **Summary:**
  ```text
  [<KODE_TC>] <Deskripsi singkat masalah/deviasi>
  ```
* **Labels (copy satu per satu + tekan `Enter`):**

```text
rest-countries-v5
```

```text
api-deviation
```

* **Priority:** `<Low / Medium / High / Critical>`
* **Description *(Copy-Paste)*:**

```markdown
### Environment Pengujian
- **API Base URL:** `https://api.restcountries.com/countries/v5`
- **Tools:** Postman v11+ / Newman CLI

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

* **Status setelah dibuat (di Board atau di dalam detail tiket):** Tidak ada kolom Status di pop-up `+ Create`. Setelah klik `Create`:
  * Jika deviasi API pihak ketiga: biarkan di **`To Do`** atau geser ke **`In Progress`** / **`In Review`** (dengan label `api-deviation`).
  * Jika bug pada skrip tim: biarkan di **`To Do` / `In Progress`** sampai diperbaiki, lalu geser ke **`Done`** setelah teratasi.

---

## 5. Checklist Bukti Jira untuk Dikumpulkan ke `dokumentasi/`
Setelah Anda memasukkan tiket di atas ke Jira Software:
1. Ambil **screenshot halaman Issues / Board Jira** yang memperlihatkan:
   * Tiket deviasi `[TC-QTA-03][TC-QTA-04]` sudah tercatat rapi dengan *Steps to Reproduce*.
   * Daftar/filter bug pada skrip tim berstatus *Critical* / *High* yang masih *Open* = **0 (kosong)**.
2. Simpan screenshot tersebut ke folder `dokumentasi/` (misalnya `jira_tickets.png`).
3. Jika sudah selesai, beri tahu saya agar bagian **2F** dan **Bagian 4 (baris 77)** di [`list pekerjaan.md`](file:///c:/Users/Desales/Perkuliahan/semester%207/sqa/UAS/list%20pekerjaan.md#L49-L77) bisa saya centang **`[x]`**.
