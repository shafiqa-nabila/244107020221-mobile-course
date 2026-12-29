# Risk Register & Keputusan Risiko Sisa - Week 15
**Proyek:** `campus_notify`  
**Tanggal Evaluasi:** 29 Desember 2026  
**Nama:** Shafiqa Nabila Maharani Khoirunnisa  
**NIM:** 244107020221  
**Kelas:** TI-3E  

---

## 1. Status Temuan & Risk Register

| ID | Deskripsi Risiko | Severity Awal | Kontrol / Hardening Diterapkan | Status Saat Ini | Risiko Sisa (*Residual Risk*) | Pemilik & Target |
|---|---|:---:|---|:---:|:---:|---|
| **SEC-001** | Release build memakai `debug` signing key & `google-services.json` ter-commit | **Tinggi** | Teridentifikasi di audit statis; rencana CI keystore via GitHub Secrets didokumentasikan. | **Terbuka** | **Tinggi** (wajib ditutup sebelum rilis Play Store) | Release Owner — Sebelum Rilis Beta Publik |
| **SEC-002** | Kebocoran detail exception mentah & PII ke UI / log | **Tinggi** | `LogRedactor.redact()` & `LogRedactor.toSafeUserMessage()` + uji widget negatif 403/401. | **Diperbaiki** | **Rendah** (selama developer konsisten memakai `LogRedactor`) | Tim Mobile — Selesai |
| **SEC-003** | Infinite loop 401, penyimpanan token kosong saat refresh gagal, serta HTTP plaintext | **Tinggi** | `SecureApiClient` (HTTPS enforcement, `_retried` guard, `clear()` saat token dicabut/kosong). | **Diperbaiki** | **Rendah** (belum ada *certificate pinning* aktif hingga domain produksi final tersedia) | Tim Mobile — Selesai |
| **SEC-004** | `TokenStore` belum diabstraksi & controller kredensial tidak di-`dispose()` | **Sedang** | `abstract interface class TokenStore`, `SecureTokenStore`, `FakeTokenStore`, `dispose()` + `.clear()`. | **Diperbaiki** | **Rendah** (perlu verifikasi Keystore langsung pada perangkat Android fisik) | Tim Mobile — Selesai |
| **SEC-005** | Deep-link notifikasi FCM tanpa allowlist rute | **Sedang** | `RouteValidator.sanitizeRoute()` berbasis allowlist dan penolakan skema/path traversal. | **Diperbaiki** | **Rendah** | Tim Mobile — Selesai |
| **SEC-006** | SQLite `offline_notes.db` tidak terenkripsi & `allowBackup` belum eksplisit `false` | **Rendah** | Pembatasan skema tabel hanya untuk catatan non-sensitif; rencana `android:allowBackup="false"`. | **Diterima** | **Rendah** | Product & Security — Ditinjau per kuartal |

---

## 2. Keputusan Menerima Risiko (*Risk Acceptance Decisions*)

1. **Penerimaan Risiko `SEC-006` (SQLite Tanpa Enkripsi SQLCipher untuk Tabel `notes`):**
   - **Alasan Eksplisit:** Data yang disimpan di `offline_notes.db` hanyalah judul dan isi catatan kuliah non-rahasia (bukan password, token JWT, NIK, atau informasi finansial). Menambahkan enkripsi SQLCipher saat ini meningkatkan kompleksitas dependensi native dan risiko kegagalan migrasi skema offline, sedangkan perlindungan kredensial sudah dipisahkan ke `SecureTokenStore` (`FlutterSecureStorage`).
   - **Syarat Batas:** Dilarang keras menyimpan field PII atau token di tabel `notes`, dan `android:allowBackup="false"` wajib ditambahkan pada `AndroidManifest.xml` sebelum rilis produksi.

2. **Penundaan *TLS Certificate Pinning* Hingga Endpoint Produksi Tetap Tersedia:**
   - **Alasan Eksplisit:** Base URL saat ini masih berupa alamat contoh (`example-campus-api.test`) dan belum memiliki sertifikat CA produksi yang stabil. Menerapkan *pinning* terhadap host contoh atau sertifikat sementara justru akan menyebabkan kegagalan koneksi total (*availability failure*) saat sertifikat server berubah.
   - **Syarat Batas:** Harus dilengkapi minimal 2 pin (primary + backup pin) pada `HttpClient` / `SecurityContext` sebelum aplikasi masuk fase rilis publik.

