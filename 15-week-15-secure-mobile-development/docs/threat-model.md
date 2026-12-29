# Threat Model & Industry Security Scenario - Week 15
**Proyek Target:** `campus_notify` (Aplikasi Catatan & Pengumuman Kampus)  
**Metodologi:** OWASP Mobile Top 10 (2024) & STRIDE-lite  
**Nama:** Shafiqa Nabila Maharani Khoirunnisa  
**NIM:** 244107020221  
**Kelas:** TI-3E  

---

## 1. Inventaris Aset, Endpoint, Storage & Permission

| Kategori | Item | Lokasi di Proyek (`campus_notify`) | Klasifikasi Sensitivitas |
|---|---|---|---|
| **Aset Kredensial** | `access_token` & `refresh_token` JWT | `lib/data/token_store.dart`, `lib/features/auth/data/repositories/auth_repository_impl.dart` | **Kritis (Rahasia)** |
| **Aset Konfigurasi** | Firebase config (`google-services.json`, FCM token) | `android/app/google-services.json`, `lib/messaging/push_service.dart` | **Tinggi** |
| **Aset Build/Release** | Signing Keystore Android | `android/app/build.gradle.kts` (saat ini masih debug key) | **Kritis** |
| **Aset Data Lokal** | Tabel SQLite `notes` (`title`, `body`, `updated_at`, `dirty`) | `lib/data/local/db.dart` (`offline_notes.db`) | **Sedang (Internal)** |
| **Endpoint Jaringan** | `https://example-campus-api.test` (auth, refresh, notes) | `lib/data/api_client.dart` | **Tinggi** |
| **Permission** | Internet & Notification permission (FCM) | `android/app/src/main/AndroidManifest.xml`, `lib/messaging/push_service.dart` | **Standar** |

---

## 2. Threat Model (Aset, Ancaman, Kontrol, Tingkat Risiko Awal)

| ID Ancaman | Aset Terdampak | Ancaman (Threat) & OWASP 2024 | Kontrol Saat Ini | Risiko Awal |
|---|---|---|---|---|
| **TH-01** | Signing Key & Binary APK/AAB | Penyerang memalsukan atau memodifikasi APK rilis karena build release memakai `signingConfig debug` (M7: Insufficient Binary Protections / M8: Security Misconfiguration). | Belum ada release keystore produksi. | **Tinggi** |
| **TH-02** | Access & Refresh Token | Penyimpanan string kosong pada token hasil refresh gagal, retry loop 401, atau akses token tanpa abstraksi teruji (M1: Improper Credential Usage / M9: Insecure Data Storage). | `FlutterSecureStorage` sudah dipakai, namun logika refresh interceptor belum memvalidasi token kosong/retry guard. | **Tinggi** |
| **TH-03** | Error Log & Layar UI | Exception mentah dari jaringan, database, atau FCM token tercetak langsung di UI (`Text('Error: $err')`) atau `debugPrint` (M6: Inadequate Privacy Controls). | Baru sebagian API error dipetakan di `api_errors.dart`; UI dan `AuthRepositoryImpl` masih menempel `$e` mentah. | **Tinggi** |
| **TH-04** | Navigasi Deep-Link FCM | Payload notifikasi push yang dimanipulasi mengarahkan aplikasi ke rute tidak sah / internal sensitif (M4: Insufficient Input/Output Validation). | `routeFromMessage` hanya mengecek `startsWith('/')` tanpa allowlist rute. | **Sedang** |
| **TH-05** | Database Lokal (`offline_notes.db`) | Pembacaan file SQLite langsung pada perangkat berstatus root atau lewat backup ADB bila `allowBackup` aktif (M9: Insecure Data Storage). | Tidak ada enkripsi SQLCipher; atribut `android:allowBackup` belum disetel eksplisit `false`. | **Sedang** |

---

## 3. Mini Project / Industry Challenge: Security Review Skenario Aplikasi Kampus

### 3.1 Tiga Aset Paling Kritis & Ancaman Relevan
1. **Token Sesi Pengguna (`access_token` & `refresh_token`)** — Ancaman: pencurian token sesi lewat memori/log yang tidak disamarkan atau inkonsistensi penyimpanan saat refresh token gagal/dicabut, memungkinkan pengambilalihan akun mahasiswa.
2. **Release Signing Key & Integritas Build (`app-release.aab`)** — Ancaman: distribusi APK/AAB yang ditandatangani dengan debug keystore atau tanpa verifikasi integritas membuat penyerang mudah melakukan *repackaging* aplikasi kampus palsu (*phishing*).
3. **Alur Navigasi & Integritas Input Klien (Login + Push Deep-Link)** — Ancaman: *credential stuffing* dengan input tidak tervalidasi, serta manipulasi payload notifikasi FCM untuk memicu navigasi tak terduga.

### 3.2 Dua Kontrol Wajib Diterapkan vs Dua Risiko yang Secara Sadar Diterima
- **Dua Kontrol Wajib Diterapkan:**
  1. **Abstraksi `TokenStore` Terenkripsi + Hardened 401/403 Interceptor (`SecureApiClient`):** Menolak base URL non-HTTPS, menolak penyimpanan token kosong, mencegah infinite retry pada 401, dan memaksa pembersihan sesi (`clear()`) ketika refresh gagal/dicabut.
  2. **Redaksi Log & Pesan Error Aman (`LogRedactor`) + Allowlist Deep-Link (`RouteValidator`):** Menyamarkan token/JWT/API key/email/NIK dari pesan error/log dan memvalidasi route notifikasi hanya ke daftar rute internal resmi.
- **Dua Risiko yang Secara Sadar Diterima (Sementara pada Fase Beta):**
  1. **Belum diterapkannya enkripsi SQLCipher pada `offline_notes.db`:** Diterima karena tabel `notes` hanya menyimpan catatan kuliah umum non-sensitif (dengan larangan menyimpan NIK, password, atau token pada tabel catatan), sementara implementasi SQLCipher menambah ukuran binary dan kompleksitas migrasi.
  2. **Belum diterapkannya SSL Certificate Pinning dinamis pada build saat ini:** Diterima sementara pada fase pra-produksi karena endpoint backend masih mock/staging; namun wajib dijadwalkan sebelum go-live produksi agar tidak mematahkan koneksi saat rotasi sertifikat mendadak.

### 3.3 Rencana Verifikasi dalam Satu Sprint (2 Minggu)
- **Hari 1–3:** Inventaris aset, audit statis (`flutter analyze --fatal-infos`, grep indikasi secret), dan penyusunan threat model.
- **Hari 4–7:** Implementasi hardening (`TokenStore`, `LogRedactor`, `SecureApiClient`, `RouteValidator`, `SecureLoginPage` dengan `dispose()`).
- **Hari 8–10:** Penulisan & eksekusi unit test + widget test negatif (401, 403, token dicabut, input invalid, redaksi PII).
- **Hari 11–14:** Pembuatan release keystore di CI Secrets, uji APK/AAB release pada perangkat uji nyata (Android Keystore & network traffic inspection), serta finalisasi Risk Register.

### 3.4 Trade-Off Keamanan, Kegunaan (*Usability*), dan Jadwal Pengembangan
- **Keamanan vs Kegunaan:** Menetapkan timeout HTTP ketat (10–15 detik) dan langsung membersihkan sesi saat refresh gagal melindungi akun dari sesi rusak, namun pengguna di jaringan kampus yang lambat harus login ulang lebih sering. Validasi kata sandi minimal 8 karakter dan format email mencegah akun lemah tanpa menyulitkan pengguna awam.
- **Keamanan vs Jadwal:** Mengimplementasikan abstraksi `TokenStore`, `LogRedactor`, dan `RouteValidator` dapat diselesaikan cepat dalam 1 sprint dengan regresi terukur. Sebaliknya, enkripsi penuh SQLite (SQLCipher) dan *certificate pinning* dengan mekanisme backup pin ditunda ke sprint rilis produksi agar tidak menghambat jadwal rilis beta internal.

