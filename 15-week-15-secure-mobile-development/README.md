## Jobsheet 15
*Nama:* Shafiqa Nabila Maharani Khoirunnisa  
*NIM:* 244107020221  
*Kelas:* TI-3E  

## Langkah-langkah beserta bukti Screenshoot:
### LAPORAN PRAKTIKUM WEEK15

<details>
<summary><h3>JOBSHEET 15</h3></summary>

<blockquote>

### Tujuan, Ruang Lingkup, dan Ringkasan Hasil
- **Tujuan:** Melakukan security review menyeluruh terhadap aplikasi Flutter (`campus_notify`), menyusun threat model, menerapkan hardening prioritas tinggi secara nyata, memverifikasi dengan uji negatif dan regresi, serta mendokumentasikan risk register.
- **Ruang Lingkup Audit:** Kode sumber dan konfigurasi Android pada `08-week-8-mid-project-review/campus_notify` serta modul hasil hardening dan pengujian terisolasi di folder `15-week-15-secure-mobile-development/`.
- **Ringkasan Hasil:**
  - Teridentifikasi **6 temuan keamanan** (`SEC-001` s.d. `SEC-006`): 4 temuan (`SEC-002`, `SEC-003`, `SEC-004`, `SEC-005`) telah diperbaiki dan diuji dengan **15/15 unit & widget tests lulus** serta **`flutter analyze --fatal-infos` 0 issues**; 1 temuan (`SEC-001` debug signing key & `google-services.json`) berstatus terbuka untuk diselesaikan sebelum rilis produksi; dan 1 temuan (`SEC-006` SQLite catatan non-sensitif) diterima secara sadar dengan syarat batas tertulis.
- **Dokumen Pendukung Lengkap:**
  - [`docs/threat-model.md`](docs/threat-model.md) — Inventaris aset, threat model, dan skenario *Industry Challenge*.
  - [`docs/security-review.md`](docs/security-review.md) — Temuan terstruktur, bukti sebelum/sesudah, dan verifikasi AI Challenge.
  - [`docs/risk-register.md`](docs/risk-register.md) — Status risiko, risiko sisa, dan justifikasi penerimaan risiko.

---

## Praktikum: Security Review dan Hardening

### 1. Alur Kerja Review & Pemeriksaan Awal
1. **Inventaris:** Mendata aset token JWT (`access_token`, `refresh_token`), `google-services.json`, SQLite `offline_notes.db`, endpoint API, dan konfigurasi Android (`build.gradle.kts`, `AndroidManifest.xml`).
2. **Review Statis:**
   - Menjalankan pencarian pola sensitif (`api_key|secret|password|token|signingConfig`) pada `lib/` dan `android/app/`.
   - Memisahkan *false positive* (nama konstanta `_accessKey = 'access_token'` dan parameter fungsi `password`) dari temuan nyata (`signingConfig = debug`, `current_key`, `renewed.token ?? ''`, dan eksposur `$err` di UI).
3. **Uji Alternatif & Keterbatasan Lingkungan:**
   - Karena Android SDK dan emulator/perangkat fisik tidak tersedia di lingkungan lokal (`Unable to locate Android SDK`), inspeksi binary `unzip -l build/app/outputs/flutter-apk/app-release.apk` dan uji keystore/pinning di perangkat nyata digantikan sementara dengan pengujian terisolasi (`FakeTokenStore` + `_StubAdapter` Dio) dan ditandai untuk verifikasi di pipeline CI / perangkat uji.

**Bukti Audit Statis Tersamarkan (Before vs Hardened):**  
![Static Security Audit](screenshots/security-scan-masked.png)

### 2. Ringkasan Temuan (`SEC-001` s.d. `SEC-006`)

| ID | Temuan | Severity | Status | Referensi Perbaikan / Keputusan |
|---|---|:---:|:---:|---|
| **SEC-001** | `buildTypes.release` memakai `debug` signing key & `google-services.json` ter-commit | **Tinggi** | **Terbuka** | Dijadwalkan ke release keystore via GitHub Secrets + restriksi SHA-1 |
| **SEC-002** | Exception mentah (`$err`, `$e`) diekspos ke UI & repository tanpa redaksi | **Tinggi** | **Diperbaiki** | `lib/security/log_redactor.dart` & `SecureLoginPage` |
| **SEC-003** | Interceptor 401 menyimpan token kosong, tanpa retry guard, & tanpa cek HTTPS | **Tinggi** | **Diperbaiki** | `lib/security/secure_api_client.dart` |
| **SEC-004** | `TokenStore` belum diabstraksi & controller login tidak di-`dispose()` | **Sedang** | **Diperbaiki** | `lib/security/token_store.dart` & `SecureLoginPage` |
| **SEC-005** | Deep-link payload FCM (`routeFromMessage`) tanpa allowlist rute | **Sedang** | **Diperbaiki** | `lib/security/route_validator.dart` |
| **SEC-006** | SQLite `offline_notes.db` tidak terenkripsi & `allowBackup` belum `false` | **Rendah** | **Diterima** | Terbatas untuk catatan kuliah non-sensitif (lihat `docs/risk-register.md`) |

### 3. Perbaikan Nyata pada Kode & Cara Verifikasi
1. **Hardening Penyimpanan & Abstraksi Token ([`lib/security/token_store.dart`](lib/security/token_store.dart)):**
   - Memisahkan kontrak `abstract interface class TokenStore`, mengaktifkan `AndroidOptions(encryptedSharedPreferences: true)` pada `SecureTokenStore`, menolak token kosong/whitespace, dan menyediakan `FakeTokenStore`.
2. **Hardening Interceptor Jaringan & HTTPS ([`lib/security/secure_api_client.dart`](lib/security/secure_api_client.dart)):**
   - Menolak `baseUrl` non-`https://`, menetapkan timeout 10–15 detik, mencegah infinite retry loop 401 via flag `_retried`, dan memaksa `tokenStore.clear()` ketika token refresh kosong atau dicabut.
3. **Redaksi Log, Validasi Deep-Link & Pembersihan Memori UI ([`lib/security/log_redactor.dart`](lib/security/log_redactor.dart), [`lib/security/route_validator.dart`](lib/security/route_validator.dart), [`lib/presentation/secure_login_page.dart`](lib/presentation/secure_login_page.dart)):**
   - Menyamarkan token Bearer, JWT, API key, email, NIK, dan password sebelum log; mengganti error mentah dengan `toSafeUserMessage()`; membatasi rute notifikasi via allowlist; serta memanggil `_passwordController.clear()` + `dispose()`.

---

## AI Challenge: Review Keamanan dengan Verifikasi

### 1. AI Prompt Challenge (Konteks Disamarkan)
Potongan kode `api_client.dart` dan `login_page.dart` telah disamarkan (`BASE_URL_PLACEHOLDER`, tanpa token/kredensial/URL nyata) lalu diajukan kepada AI dengan peran reviewer keamanan aplikasi mobile untuk memetakan temuan ke **OWASP Mobile Top 10 (2024)**.

### 2. Ringkasan AI Verification Checklist
- **Diterima & Diperbaiki:** Validasi hasil refresh 401 agar tidak menyimpan token kosong serta penambahan guard anti-infinite-loop (`SEC-003`), dan redaksi pesan error UI (`SEC-002`).
- **Ditolak (*False Positive*):** Klaim AI bahwa token disimpan di `SharedPreferences` biasa ditolak karena setelah diverifikasi di `08-week-8-mid-project-review/campus_notify/lib/data/token_store.dart`, proyek sudah menggunakan `FlutterSecureStorage`. AI juga sempat mengusulkan menonaktifkan auto-refresh token, yang ditolak demi menjaga *usability* dan diganti dengan single-retry guard + `clear()`.
- **Temuan Terlewat AI (*False Negative*):** AI tidak mendeteksi `signingConfig = debug` di `build.gradle.kts` maupun absennya allowlist pada `routeFromMessage` karena file tersebut di luar potongan kode awal, sehingga ditambahkan lewat audit manual.

### 3. Refactoring Challenge
Dipilih temuan prioritas tinggi **`SEC-003`** (interceptor 401) untuk direfactor menjadi `SecureApiClient` dengan HTTPS enforcement, validasi non-empty refresh token, `_retried` guard, dan pembersihan sesi otomatis — dibuktikan dengan 4 unit test positif & negatif di [`test/security_hardening_test.dart`](test/security_hardening_test.dart).

---

## Testing dan Verifikasi Keamanan

Seluruh verifikasi dijalankan ulang setelah perbaikan akhir pada folder `15-week-15-secure-mobile-development`:
- `dart format --output=none --set-exit-if-changed .` $\rightarrow$ `Formatted 7 files (0 changed) in 0.02 seconds.`
- `flutter analyze --fatal-infos` $\rightarrow$ `No issues found! (ran in 4.1s)`
- `flutter test` $\rightarrow$ `00:01 +15: All tests passed!`
  - **12 Unit Tests** ([`test/security_hardening_test.dart`](test/security_hardening_test.dart)): simpan/baca/hapus token (`logout menghapus token`), penolakan token kosong, error read storage, redaksi log PII/JWT/API key, pemetaan aman 401/403, allowlist deep-link & penolakan URL eksternal/traversal, penolakan `http://`, retry tunggal 401, pembersihan sesi saat token dicabut, serta uji negatif 403 tanpa refresh.
  - **3 Widget Tests** ([`test/secure_login_page_test.dart`](test/secure_login_page_test.dart)): penolakan email/kata sandi tidak valid, alur login-logout membersihkan token, dan masking error 403 agar stack trace tidak tampil di UI.

**Bukti Verifikasi (`flutter analyze --fatal-infos` & `flutter test`):**  
![Security Verification Tests](screenshots/security-tests-passed.png)

> **Catatan Keterbatasan:** Unit test menggunakan `FakeTokenStore` dan stub adapter Dio tidak membuktikan perilaku hardware Android Keystore maupun TLS certificate pinning pada jaringan nyata; keduanya wajib diuji pada perangkat/emulator sah sebelum rilis produksi.

---

## Mini Project / Industry Challenge
Disusun lengkap pada [`docs/threat-model.md`](docs/threat-model.md) untuk skenario aplikasi kampus `campus_notify`:
- **3 Aset Kritis:** Token sesi (`access_token`/`refresh_token`), Release Signing Key (`app-release.aab`), dan Integritas alur login + deep-link FCM.
- **2 Kontrol Wajib:** Abstraksi `TokenStore` + `SecureApiClient` (HTTPS + 401/403 guard), serta `LogRedactor` + `RouteValidator`.
- **2 Risiko Diterima Sementara:** SQLite `offline_notes.db` tanpa SQLCipher (hanya untuk catatan non-sensitif) dan penundaan *certificate pinning* hingga domain produksi stabil.
- **Rencana 1 Sprint & Trade-Off:** Pembagian verifikasi 14 hari beserta pertimbangan keseimbangan antara keamanan, kenyamanan login ulang pengguna (*usability*), dan jadwal rilis beta.

---

## Refleksi

1. **Risiko keamanan apa yang paling berdampak pada aplikasi Anda dan mengapa?**
   - Risiko paling berdampak adalah **penggunaan `debug` signing key pada build release (`SEC-001`)** dan **kelemahan manajemen sesi/refresh 401 (`SEC-003`)**. Debug keystore memungkinkan pihak lain memodifikasi atau memalsukan aplikasi tanpa terdeteksi oleh verifikasi tanda tangan rilis, sementara interceptor 401 yang menyimpan token kosong atau gagal membersihkan sesi saat token dicabut dapat menyebabkan akun terkunci dalam status autentikasi rusak atau memicu request berulang tanpa otorisasi valid.

2. **Kontrol mana yang gagal atau belum ada, dan bagaimana Anda memprioritaskan perbaikannya?**
   - Kontrol yang belum ada/gagal sebelumnya meliputi validasi hasil refresh token + guard retry pada `api_client.dart`, redaksi exception mentah di UI/repository, abstraksi `TokenStore` untuk testing, allowlist deep-link notifikasi, serta release keystore produksi. Prioritas perbaikan diurutkan berdasarkan **severity dan kemudahan eksekusi**: memperbaiki celah kode berisiko tinggi terlebih dahulu (`SEC-003`, `SEC-002`, `SEC-004`, `SEC-005`) yang dapat langsung diverifikasi dengan test otomatis, lalu menjadwalkan `SEC-001` (konfigurasi keystore & restriksi `google-services.json` di CI Secrets) sebelum rilis ke Play Store.

3. **Bagian mana dari hasil AI yang Anda tolak setelah verifikasi, dan apa alasannya?**
   - Dua saran AI ditolak setelah verifikasi langsung ke kode sumber. Pertama, klaim bahwa aplikasi menyimpan token di `SharedPreferences` tidak terenkripsi ditolak sebagai *false positive* karena `lib/data/token_store.dart` faktanya sudah memakai `FlutterSecureStorage`. Kedua, saran AI untuk menghapus fitur *auto-refresh token* ditolak karena akan memaksa pengguna login ulang setiap kali access token kedaluwarsa; sebagai gantinya diterapkan *single-retry guard* (`_retried`) yang aman dan pembersihan sesi otomatis bila refresh gagal.

4. **Risiko sisa apa yang Anda terima, dan dengan justifikasi apa?**
   - Risiko sisa yang diterima adalah **penyimpanan catatan kuliah pada `offline_notes.db` tanpa enkripsi SQLCipher (`SEC-006`)** dan **penundaan *TLS certificate pinning*** selama fase pra-produksi. Justifikasinya: tabel `notes` tidak menyimpan kredensial maupun PII sensitif (kredensial tetap disimpan terenkripsi oleh `SecureTokenStore`), sedangkan penambahan SQLCipher dan *pinning* terhadap host contoh berisiko mematahkan migrasi offline maupun konektivitas saat sertifikat server staging berganti. Keduanya diberi syarat batas tegas dan dijadwalkan untuk ditinjau ulang sebelum rilis produksi publik.

</blockquote>
</details>

