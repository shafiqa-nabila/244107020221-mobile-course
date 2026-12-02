# Dokumentasi Evaluasi Pipeline CI/CD - Week 13
**Proyek Target:** `08-week-8-mid-project-review/campus_notify`  
**Workflow File:** `.github/workflows/ci.yml` (salinan referensi di `13-week-13-ci-cd-automation/workflow/ci.yml`)  
**Nama:** Shafiqa Nabila Maharani Khoirunnisa  
**NIM:** 244107020221  
**Kelas:** TI-3E  

---

## 1. Arsitektur Pipeline CI/CD

Workflow menggunakan dua *job* berurutan pada runner `ubuntu-latest` dengan *working directory* `08-week-8-mid-project-review/campus_notify`:

1. **Trigger Events:**
   - `push` ke branch `main` dan `develop`
   - `pull_request` menuju branch `main` dan `develop`
   - `workflow_dispatch` untuk eksekusi manual dari tab **Actions**
2. **Job 1 — `verify` (`Format, Analyze & Test`):**
   - `actions/checkout@v4`
   - `subosito/flutter-action@v2` (`channel: stable`, `cache: true`)
   - `flutter pub get`
   - `dart format --output=none --set-exit-if-changed .`
   - `flutter analyze`
   - `flutter test --reporter expanded`
3. **Job 2 — `build` (`Build APK & AAB Artifacts`):**
   - Bergantung pada `needs: verify` (jika format, analisis, atau test gagal, job `build` tidak akan dijalankan dan status workflow gagal).
   - `actions/setup-java@v4` (`distribution: temurin`, `java-version: "17"`)
   - `subosito/flutter-action@v2` (`channel: stable`, `cache: true`)
   - `flutter pub get`
   - `flutter build apk --release`
   - `flutter build appbundle --release`
   - `actions/upload-artifact@v4`:
     - `campus-notify-release-apk` $\rightarrow$ `08-week-8-mid-project-review/campus_notify/build/app/outputs/flutter-apk/app-release.apk`
     - `campus-notify-release-aab` $\rightarrow$ `08-week-8-mid-project-review/campus_notify/build/app/outputs/bundle/release/app-release.aab`

---

## 2. Hasil Pemeriksaan Lokal (Pre-Push Verification)

Sebelum workflow di-push ke GitHub, seluruh pemeriksaan pada job `verify` telah dijalankan langsung pada direktori proyek target:

| Pemeriksaan | Perintah | Hasil Teramati |
|---|---|---|
| Format Dart | `dart format --output=none --set-exit-if-changed .` | `Formatted 29 files (0 changed) in 0.11 seconds.` (Exit code `0`) |
| Analisis Statis | `flutter analyze` | `No issues found! (ran in 122.7s)` (Exit code `0`) |
| Pengujian Unit & Widget | `flutter test` | `00:00 +10: All tests passed!` (10 test kasus pada `auth_push_test.dart`, `format_test.dart`, `get_notes_test.dart`, `widget_test.dart`) |

---

## 3. Rencana Versi Berikutnya (*Next Release Versioning*)

Saat ini `08-week-8-mid-project-review/campus_notify/pubspec.yaml` menggunakan versi:
- `version: 1.0.0+1` (`versionName = 1.0.0`, `versionCode = 1`)

Untuk rilis berikutnya setelah pipeline CI/CD aktif, gunakan skema **Semantic Versioning (`MAJOR.MINOR.PATCH+BUILD_NUMBER`)**:

| Jenis Rilis | Target Versi | Kapan Digunakan |
|---|---|---|
| **Patch / Hotfix** | `1.0.1+2` | Perbaikan bug kecil tanpa perubahan API/fitur baru (misal: perbaikan edge case validasi). |
| **Minor Feature Release (Direkomendasikan)** | `1.1.0+2` | Rilis fitur baru yang kompatibel ke belakang (misal: integrasi search notes & hardening signing rilis). |
| **Major Release** | `2.0.0+3` | Perubahan besar pada arsitektur, skema database lokal, atau kontrak API yang tidak kompatibel ke belakang. |

> **Catatan Android Play Console:** Setiap unggahan AAB ke Google Play Store wajib memiliki `versionCode` (angka setelah tanda `+`) yang meningkat secara monoton (misal `+1` $\rightarrow$ `+2`, atau otomatis menggunakan `--build-number=${{ github.run_number }}` saat build CI).

---

## 4. Audit Risiko Keamanan yang Masih Perlu Ditangani

Berdasarkan inspeksi langsung terhadap berkas proyek `08-week-8-mid-project-review/campus_notify`:

| No | Risiko Keamanan | Lokasi / Bukti di Kode | Dampak | Mitigasi yang Diperlukan |
|:--:|---|---|---|---|
| **1** | **Release build memakai `debug` signing key** | `android/app/build.gradle.kts` baris 30: `signingConfig = signingConfigs.getByName("debug")` | APK/AAB release tidak memenuhi syarat produksi Google Play Store dan rentan terhadap pemalsuan tanda tangan aplikasi. | Buat release keystore khusus, simpan keystore terenkripsi (Base64) + kredensial (`KEY_ALIAS`, `KEYSTORE_PASSWORD`, `KEY_PASSWORD`) di **GitHub Actions Secrets**, lalu muat melalui `key.properties` saat CI berjalan. |
| **2** | **Konfigurasi `google-services.json` ter-commit di repository publik** | `android/app/google-services.json` (menyimpan `project_id` dan `api_key`) | Kunci API Firebase yang tidak dibatasi dapat disalahgunakan pihak luar untuk menghabiskan kuota proyek Firebase. | Terapkan pembatasan (*API key restrictions*) berdasarkan **Package Name + SHA-1 fingerprint** di Google Cloud Console, atau injeksikan `google-services.json` dari GitHub Secrets pada saat pipeline berjalan. |
| **3** | **Belum ada branch protection & secret scanning otomatis** | Pengaturan repository GitHub | Perubahan dengan test gagal atau token sensitif masih bisa di-push langsung ke `main` bila proteksi branch belum diaktifkan. | Aktifkan **Branch Protection Rules** di GitHub (*Require status checks to pass before merging* untuk job `verify`), serta aktifkan *GitHub Secret Scanning* dan *Dependabot*. |
| **4** | **Retensi & akses artefak build** | `.github/workflows/ci.yml` (`retention-days: 14`) | Pada repository publik, siapa pun dapat mengunduh artefak APK/AAB selama masa retensi. | Pastikan tidak ada secret hardcode/staging internal di dalam binary sebelum merilis, dan gunakan environment approval (*GitHub Environments*) khusus untuk job deployment ke Play Store. |

