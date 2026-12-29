# Laporan Security Review & Hardening - Week 15
**Proyek yang Direview:** `08-week-8-mid-project-review/campus_notify`  
**Kode Hardening & Verifikasi:** `15-week-15-secure-mobile-development/`  
**Nama:** Shafiqa Nabila Maharani Khoirunnisa  
**NIM:** 244107020221  
**Kelas:** TI-3E  

---

## 1. Alur Kerja & Pemeriksaan Awal

1. **Inventaris:** Mendata aset token, `google-services.json`, SQLite `offline_notes.db`, endpoint API, serta konfigurasi Android (`build.gradle.kts`, `AndroidManifest.xml`).
2. **Review Statis:** Menjalankan `flutter analyze --fatal-infos`, pencarian pola sensitif (`api_key`, `secret`, `password`, `token`, `signingConfig`), dan meninjau konteks kode satu per satu untuk memisahkan *false positive* (nama parameter fungsi `login({required String password})`) dari temuan nyata.
3. **Uji Dinamis / Alternatif:** Karena Android SDK & perangkat fisik tidak terpasang di lingkungan lokal (`Unable to locate Android SDK`), inspeksi binary `unzip -l app-release.apk` dan uji Keystore pada perangkat nyata digantikan dengan pengujian unit/widget terisolasi menggunakan `FakeTokenStore` dan `_StubAdapter` Dio serta dicatat sebagai keterbatasan.
4. **Hardening & Uji Ulang:** Menerapkan perbaikan nyata pada modul `lib/security/` dan `lib/presentation/`, lalu memverifikasi ulang dengan `flutter analyze --fatal-infos` dan `flutter test`.

---

## 2. Daftar Temuan Keamanan

| Field | Detail Temuan |
|---|---|
| **ID** | **SEC-001** |
| **Temuan** | Konfigurasi build release Android masih memakai `debug` signing key (`signingConfigs.getByName("debug")`) dan `google-services.json` ter-commit. |
| **Bukti** | `08-week-8-mid-project-review/campus_notify/android/app/build.gradle.kts` baris 30 (`signingConfig = signingConfigs.getByName("debug")`); `android/app/google-services.json` baris 16–18 (`"api_key": [{"current_key": "[REDACTED]"}]`). |
| **Dampak** | APK/AAB release dapat dipalsukan atau ditolak oleh Play Store; kunci API Firebase tanpa pembatasan rentan disalahgunakan. |
| **Kemungkinan** | Tinggi (selama belum ada release keystore produksi). |
| **Severity** | **Tinggi** |
| **Mitigasi** | Gunakan release keystore terpisah melalui GitHub Secrets + `key.properties`, serta batasi API key Firebase berdasarkan Package Name + SHA-1 di Google Cloud Console. |
| **Status** | **Terbuka (Terjadwal pada rilis produksi)** — terdokumentasi di `risk-register.md`. |

| Field | Detail Temuan |
|---|---|
| **ID** | **SEC-002** |
| **Temuan** | Pesan exception mentah (`$err` / `$e`) diekspos langsung ke UI dan repository tanpa redaksi data sensitif. |
| **Bukti** | `notes_page.dart:17` (`Text('Error: $err')`), `login_page.dart:50` (`Text('Error: ${authState.error}')`), dan `auth_repository_impl.dart:37,57` (`'Login gagal: $e'`, `'Refresh gagal: $e'`). |
| **Dampak** | Stack trace internal, path database, atau potongan token/email pada exception dapat terlihat oleh pengguna atau tercatat pada screenshot/log bug report. |
| **Kemungkinan** | Sedang. |
| **Severity** | **Tinggi** |
| **Mitigasi** | Buat `LogRedactor.redact()` untuk menyamarkan Bearer token/JWT/API key/email/NIK/password dan `LogRedactor.toSafeUserMessage()` untuk UI. |
| **Status** | **Diperbaiki** (pada `lib/security/log_redactor.dart` & `lib/presentation/secure_login_page.dart`). |

| Field | Detail Temuan |
|---|---|
| **ID** | **SEC-003** |
| **Temuan** | Interceptor 401 pada `api_client.dart` menyimpan token kosong (`renewed.token ?? ''`), tidak mencegah recursive retry 401, dan tidak memvalidasi protokol HTTPS. |
| **Bukti** | `08-week-8-mid-project-review/campus_notify/lib/data/api_client.dart:24-27` (`await store.save(access: renewed.token ?? '', refresh: refresh)` tanpa pengecekan null/empty ataupun flag `_retried`). |
| **Dampak** | Menyebabkan infinite loop request 401, gagal membersihkan sesi saat token dicabut, serta risiko pengiriman header Authorization lewat HTTP plaintext jika `baseUrl` salah konfigurasi. |
| **Kemungkinan** | Sedang. |
| **Severity** | **Tinggi** |
| **Mitigasi** | Terapkan `SecureApiClient` yang memaksa skema `https://`, timeout eksplisit, flag `_retried` tunggal, penolakan token kosong, serta `tokenStore.clear()` saat refresh gagal. |
| **Status** | **Diperbaiki** (pada `lib/security/secure_api_client.dart`). |

| Field | Detail Temuan |
|---|---|
| **ID** | **SEC-004** |
| **Temuan** | `TokenStore` belum memiliki abstraksi interface untuk testing terisolasi dan `LoginPage` tidak memanggil `dispose()` pada controller input kredensial. |
| **Bukti** | `lib/data/token_store.dart` (kelas konkret langsung) dan `lib/features/auth/presentation/pages/login_page.dart:14-15` (`_email`, `_password` tanpa `dispose()`). |
| **Dampak** | Kredensial tetap tertahan di memori widget lebih lama setelah halaman ditutup; keamanan akses token sulit diuji secara deterministik. |
| **Kemungkinan** | Sedang. |
| **Severity** | **Sedang** |
| **Mitigasi** | Pisahkan kontrak `abstract interface class TokenStore` dengan `SecureTokenStore` (`encryptedSharedPreferences: true`) dan `FakeTokenStore`; bersihkan & dispose controller di `SecureLoginPage`. |
| **Status** | **Diperbaiki** (pada `lib/security/token_store.dart` & `lib/presentation/secure_login_page.dart`). |

| Field | Detail Temuan |
|---|---|
| **ID** | **SEC-005** |
| **Temuan** | Validasi deep-link payload FCM pada `routeFromMessage` hanya mengecek `startsWith('/')` tanpa allowlist rute resmi. |
| **Bukti** | `lib/core/format.dart:32-35` dan `lib/messaging/push_service.dart:68-89`. |
| **Dampak** | Payload push yang dimanipulasi berpotensi memicu rute tidak diinginkan atau kesalahan navigasi pada aplikasi. |
| **Kemungkinan** | Rendah–Sedang. |
| **Severity** | **Sedang** |
| **Mitigasi** | Terapkan `RouteValidator.sanitizeRoute()` berbasis allowlist (`/`, `/notes`, `/login`, dan `/pengumuman/\d+`) dan tolak skema eksternal serta path traversal (`..`). |
| **Status** | **Diperbaiki** (pada `lib/security/route_validator.dart`). |

| Field | Detail Temuan |
|---|---|
| **ID** | **SEC-006** |
| **Temuan** | Database SQLite lokal `offline_notes.db` menyimpan data catatan dalam bentuk plaintext dan `android:allowBackup` belum disetel `false`. |
| **Bukti** | `lib/data/local/db.dart:5-19` dan `android/app/src/main/AndroidManifest.xml:2-5`. |
| **Dampak** | Catatan lokal dapat terbaca pada perangkat root atau melalui cadangan ADB bila backup aktif. |
| **Kemungkinan** | Rendah (hanya berdampak bila perangkat di-root atau akses fisik ADB terbuka). |
| **Severity** | **Rendah** |
| **Mitigasi** | Tambahkan `android:allowBackup="false"` pada manifest rilis dan larang penyimpanan PII/kredensial di tabel `notes`. |
| **Status** | **Diterima sementara** untuk catatan non-sensitif (lihat `risk-register.md`). |

---

## 3. Bukti Perbaikan Nyata (Sebelum vs Sesudah)

### Perbaikan 1 — Hardening Refresh Interceptor & HTTPS Enforcement (`SEC-003`)
- **Sebelum (`api_client.dart`):**
  ```dart
  final renewed = await auth.refresh(refresh);
  await store.save(access: renewed.token ?? '', refresh: refresh);
  final retry = await dio.fetch(e.requestOptions..headers['Authorization'] = 'Bearer ${renewed.token}');
  ```
- **Sesudah (`lib/security/secure_api_client.dart`):**
  Menolak `baseUrl` non-HTTPS, memeriksa `!alreadyRetried`, menolak `renewed == null || renewed.trim().isEmpty` lalu membersihkan sesi dengan `tokenStore.clear()`, dan tidak melakukan refresh pada status `403`.
- **Cara Verifikasi:** Dijalankan test unit `401 memperbarui token dan mengulang request tepat sekali`, `token dicabut -> membersihkan sesi`, serta `403 akses objek pengguna lain ditolak tanpa refresh` di `test/security_hardening_test.dart`.

### Perbaikan 2 — Redaksi Log & Error Aman UI (`SEC-002`)
- **Sebelum (`login_page.dart` / `auth_repository_impl.dart`):**
  Menampilkan `Text('Error: ${authState.error}')` dan mengembalikan `'Login gagal: $e'` langsung.
- **Sesudah (`lib/security/log_redactor.dart` & `lib/presentation/secure_login_page.dart`):**
  `LogRedactor.redact()` menyamarkan Bearer token, JWT, API key, email, NIK, dan password; `LogRedactor.toSafeUserMessage()` memastikan string stack trace internal tidak pernah tampil ke layar.
- **Cara Verifikasi:** Test unit `LogRedactor` dan test widget `sesi kedaluwarsa (401) dan penolakan akses (403) tidak bocor detail` di `test/secure_login_page_test.dart`.

### Perbaikan 3 — Abstraksi `TokenStore`, `dispose()` Kredensial & Allowlist Deep-Link (`SEC-004`, `SEC-005`)
- **Sebelum:** `TokenStore` terikat langsung ke `FlutterSecureStorage`, controller password tanpa `dispose()`, dan `routeFromMessage` tanpa allowlist.
- **Sesudah:** Dibuat `abstract interface class TokenStore` + `SecureTokenStore` + `FakeTokenStore`, pembersihan `_passwordController.clear()` + `dispose()`, serta `RouteValidator.sanitizeRoute()`.
- **Cara Verifikasi:** Test unit `FakeTokenStore` (simpan, logout hapus token, tolak token kosong) dan `RouteValidator` (tolak `https://`, `javascript:`, `../admin`).

---

## 4. AI Challenge: Review Keamanan dengan Verifikasi

### 4.1 Prompt yang Dikirim (Konteks Disamarkan)
```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: aplikasi Flutter, autentikasi JWT, Dio, penyimpanan lokal.
Tugas: petakan potongan kode berikut ke OWASP Mobile Top 10 (2024).
Untuk setiap temuan, berikan: kategori, alasan, dampak, bukti yang perlu diperiksa,
dan langkah verifikasi. Tandai ketidakpastian. Jangan mengarang API atau perilaku paket.

Kode (sudah disamarkan):
// api_client.dart (URL dan token disamarkan menjadi BASE_URL_PLACEHOLDER)
final dio = Dio(BaseOptions(baseUrl: 'https://BASE_URL_PLACEHOLDER'));
// onError 401 -> await auth.refresh(refresh); await store.save(access: renewed.token ?? '', refresh: refresh);
// login_page.dart -> Text('Error: ${authState.error}')
```

### 4.2 AI Verification Checklist

| Pertanyaan Verifikasi | Hasil Verifikasi Terhadap Kode Sebenarnya |
|---|---|
| Apakah temuan merujuk kode yang benar-benar ada pada versi saat ini? | **Ya.** `api_client.dart:24` dan `login_page.dart:50` benar ada di repository. |
| Apakah ada *false positive* akibat konteks yang tidak lengkap? | **Ya (1 ditolak).** AI menandai `TokenStore` berpotensi menyimpan token di `SharedPreferences` karena tidak melihat import `flutter_secure_storage`; setelah dicek pada `lib/data/token_store.dart`, proyek sudah memakai `FlutterSecureStorage`. |
| Apakah ada *false negative* yang tidak disebutkan AI? | **Ya.** AI tidak menyebutkan `signingConfig = debug` pada `android/app/build.gradle.kts:30` dan belum adanya allowlist pada `routeFromMessage` karena dua file tersebut tidak ikut ditempel pada prompt awal. |
| Apakah rekomendasi masih berlaku untuk versi paket yang digunakan? | **Ya.** `Options` / `extra` pada Dio `5.x` dan `AndroidOptions(encryptedSharedPreferences: true)` pada `flutter_secure_storage` `9.x` valid dan dikompilasi bersih. |
| Apakah perbaikan berpotensi menimbulkan risiko baru? | **Terkendali.** Flag `_retried` berpotensi mencegah retry kedua jika jaringan putus tepat setelah refresh, namun jauh lebih aman daripada infinite loop 401. |
| Apakah tersedia test, bukti reproduksi, atau dokumentasi resmi? | **Ya.** Seluruh temuan prioritas tinggi dibuktikan dengan unit test & widget test pada `test/`. |

### 4.3 Refactoring Challenge (Temuan Prioritas Tinggi Pilihan)
- **Temuan Terpilih:** `SEC-003` — Risiko penyimpanan access token kosong dan infinite retry loop pada interceptor 401 `api_client.dart`.
- **Koreksi & Keputusan Akhir:** Menerima temuan AI soal validasi hasil refresh dan single-retry guard, menolak usulan AI untuk menonaktifkan seluruh auto-refresh (karena menurunkan UX saat access token kedaluwarsa), lalu merefactor menjadi `SecureApiClient` dengan HTTPS check, `_retried` guard, validasi non-empty token, dan pembersihan sesi otomatis (`tokenStore.clear()`). Diverifikasi melalui 4 test kasus pada `SecureApiClient` di `test/security_hardening_test.dart`.

