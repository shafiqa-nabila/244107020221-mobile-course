## Jobsheet 13
*Nama:* Shafiqa Nabila Maharani Khoirunnisa  
*NIM:* 244107020221  
*Kelas:* TI-3E  

## Langkah-langkah beserta bukti Screenshoot:
### LAPORAN PRAKTIKUM WEEK13

<details>
<summary><h3>JOBSHEET 13</h3></summary>

<blockquote>

### Langkah Praktikum :

## Menjalankan dan Mengevaluasi Pipeline CI/CD

Pada praktikum ini diterapkan pipeline **CI/CD otomatis menggunakan GitHub Actions** pada proyek Flutter `campus_notify` (`08-week-8-mid-project-review/campus_notify`). Konfigurasi workflow aktif diletakkan pada root repository di [`.github/workflows/ci.yml`](../.github/workflows/ci.yml) dengan salinan referensi di [`workflow/ci.yml`](workflow/ci.yml).

---

### 1. Konfigurasi Workflow CI/CD

Workflow `Flutter CI/CD Pipeline` dirancang untuk berjalan otomatis pada event:
- `push` ke branch `main` dan `develop`
- `pull_request` menuju branch `main` dan `develop`
- `workflow_dispatch` (eksekusi manual melalui tab **Actions**)

Pipeline dibagi menjadi dua *job* berurutan agar kegagalan pada tahap verifikasi langsung menghentikan proses build artefak:

#### A. Job 1 — `verify` (`Format, Analyze & Test`)
1. `actions/checkout@v4` — Mengambil kode sumber dari repository.
2. `subosito/flutter-action@v2` (`channel: stable`, `cache: true`) — Menyiapkan Flutter SDK dengan cache dependensi.
3. `flutter pub get` — Mengunduh package dari `pubspec.yaml` / `pubspec.lock`.
4. `dart format --output=none --set-exit-if-changed .` — Memastikan seluruh kode Dart terformat standar (gagal bila ada file belum terformat).
5. `flutter analyze` — Menjalankan analisis statis untuk menangkap error/warning lint.
6. `flutter test --reporter expanded` — Menjalankan seluruh unit test dan widget test (gagal bila ada test merah).

#### B. Job 2 — `build` (`Build APK & AAB Artifacts`, `needs: verify`)
1. `actions/checkout@v4` dan `actions/setup-java@v4` (Temurin JDK 17).
2. `subosito/flutter-action@v2` (`channel: stable`, `cache: true`).
3. `flutter pub get`.
4. `flutter build apk --release` — Menghasilkan `build/app/outputs/flutter-apk/app-release.apk`.
5. `flutter build appbundle --release` — Menghasilkan `build/app/outputs/bundle/release/app-release.aab`.
6. `actions/upload-artifact@v4` (`if-no-files-found: error`, `retention-days: 14`) — Menyimpan dua artefak terpisah:
   - `campus-notify-release-apk`
   - `campus-notify-release-aab`

> **Mekanisme Fail-Fast:** Karena job `build` memiliki dependensi `needs: verify`, apabila ada pelanggaran format, warning `flutter analyze`, atau kegagalan `flutter test`, job `verify` akan berhenti dengan status **Failed** dan job `build` tidak akan dijalankan (status **Skipped**).

---

### 2. Verifikasi Lokal Sebelum Push (*Pre-Flight Checks*)

Seluruh langkah pemeriksaan pada job `verify` telah dijalankan secara lokal pada `08-week-8-mid-project-review/campus_notify` dengan hasil sebagai berikut:

| Langkah Pemeriksaan | Perintah | Hasil Teramati | Status |
|---|---|---|:---:|
| Format Dart | `dart format --output=none --set-exit-if-changed .` | `Formatted 29 files (0 changed) in 0.11 seconds.` | **Pass** |
| Analisis Statis | `flutter analyze` | `No issues found! (ran in 122.7s)` | **Pass** |
| Pengujian Otomatis | `flutter test` | `00:00 +10: All tests passed!` (10 test dari 4 file test) | **Pass** |

**Bukti Verifikasi Lokal (`dart format`, `flutter analyze`, `flutter test`):**  
![Local CI Checks](screenshots/local-ci-checks.png)

---

### 3. Langkah Menjalankan & Mengevaluasi di GitHub Actions

Setelah melakukan `git commit` dan `git push origin main` (atau membuka Pull Request):
1. Buka repository di GitHub $\rightarrow$ klik tab **Actions**.
2. Pilih workflow **Flutter CI/CD Pipeline** dan buka *run* terbaru sesuai commit yang baru di-push.
3. Tinjau tiap *step* pada job `verify` (`Format, Analyze & Test`) dan job `build` (`Build APK & AAB Artifacts`).
4. *(Uji Negatif Opsional)* Untuk membuktikan kegagalan test membatalkan job, ubah sementara salah satu assertion test agar gagal di branch PR: job `verify` akan gagal dan `build` tidak menghasilkan artefak.
5. Pada *run* yang berstatus hijau, gulir ke bagian **Artifacts** di halaman ringkasan run, lalu unduh `campus-notify-release-apk` dan `campus-notify-release-aab`.
6. Catat SHA commit dan lampirkan tangkapan layar tab Actions pada tabel di bawah ini setelah push dijalankan:

| Item Evaluasi GitHub Actions | Keterangan / Nilai |
|---|---|
| **Branch / Trigger** | `main` (`push` / `pull_request`) |
| **Commit Hash Penghasil Artefak** | *(Isi dengan commit SHA setelah menjalankan `git push`)* |
| **Status Job `verify`** | *(Verifikasi hijau di tab GitHub Actions)* |
| **Status Job `build` & Artefak** | `campus-notify-release-apk` & `campus-notify-release-aab` |

---

## Dokumentasi Versi Berikutnya, Pemeriksaan, dan Risiko Keamanan

Detail evaluasi lengkap tersimpan di [`docs/ci-cd-evaluation.md`](docs/ci-cd-evaluation.md).

### 1. Versi Berikutnya (*Next Release Versioning*)
- **Versi Saat Ini (`pubspec.yaml`):** `1.0.0+1` (`versionName`: `1.0.0`, `versionCode`: `1`).
- **Target Versi Berikutnya:** `1.1.0+2` (Minor Feature Release) atau `1.0.1+2` (Patch Release).
- **Aturan Kenaikan:** `versionCode` wajib selalu bertambah (+1 atau memakai `--build-number=${{ github.run_number }}`) agar diterima oleh Google Play Console.

### 2. Pemeriksaan yang Dijalankan oleh Pipeline
1. **Consistency & Style Check:** `dart format --output=none --set-exit-if-changed .`
2. **Static Type & Lint Check:** `flutter analyze`
3. **Behavioral Regression Check:** `flutter test --reporter expanded`
4. **Release Packaging Check:** `flutter build apk --release` dan `flutter build appbundle --release`

### 3. Risiko Keamanan yang Masih Perlu Ditangani

| No | Risiko Keamanan | Kondisi Saat Ini | Mitigasi yang Harus Dilakukan Sebelum Rilis |
|:--:|---|---|---|
| **1** | **Signing key release masih memakai debug key** | `android/app/build.gradle.kts` masih mengatur `signingConfig = signingConfigs.getByName("debug")` pada `buildTypes.release`. | Buat release keystore produksi, simpan dalam bentuk Base64 beserta password dan alias di **GitHub Actions Secrets**, lalu konfigurasi `key.properties` saat build CI. |
| **2** | **`google-services.json` ter-commit di repository** | File `android/app/google-services.json` menyimpan `project_id` dan `api_key` di dalam riwayat Git. | Batasi API key di Google Cloud Console berdasarkan **Package Name + SHA-1** aplikasi, atau suntikkan file konfigurasi melalui GitHub Secrets saat build. |
| **3** | **Belum ada branch protection & secret scanning** | Push langsung ke `main` belum diblokir otomatis bila status check belum diwajibkan di pengaturan GitHub. | Aktifkan *Branch Protection Rule* (`Require status checks to pass before merging` untuk job `verify`), serta aktifkan *Secret Scanning* dan *Dependabot*. |
| **4** | **Akses publik ke artefak build** | Artefak APK/AAB disimpan selama 14 hari pada repository GitHub. | Pastikan tidak ada URL staging/kredensial sensitif tertanam di APK/AAB, dan gunakan *GitHub Environment protection* sebelum distribusi otomatis ke Play Store. |

---

## Refleksi

1. **Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?**
   - Pipeline CI secara otomatis menangkap tiga kategori masalah sebelum kode di-merge ke branch utama:
     1. **Ketidakkonsistenan format kode** (`dart format --set-exit-if-changed`) yang dapat mengotori *diff* saat code review.
     2. **Kesalahan tipe, import tidak terpakai, dan pelanggaran aturan lint** melalui `flutter analyze`.
     3. **Regresi logika maupun UI** melalui `flutter test`, serta kegagalan kompilasi Android Gradle (`flutter build apk` / `appbundle`) yang mungkin tidak terdeteksi jika pengembang hanya menjalankan tes unit di lokal.

2. **Informasi apa yang Anda butuhkan untuk menyelidiki build yang gagal?**
   - Untuk mendiagnosis build CI yang gagal secara cepat, informasi utama yang dibutuhkan adalah:
     1. **Commit SHA dan diff perubahan** yang memicu pipeline tersebut.
     2. **Nama job dan step spesifik yang gagal** beserta *exit code* dan *stack trace* pada log GitHub Actions (misalnya output kegagalan `flutter test --reporter expanded` atau log error Gradle pada `build`).
     3. **Versi environment runner** (versi Flutter SDK, Dart SDK, Java/JDK, Gradle, dan Android Gradle Plugin yang tercatat pada step setup).
     4. **Status dependensi** (`pubspec.lock` untuk memastikan apakah kegagalan dipicu perubahan versi package transitif).

3. **Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?**
   - Meskipun CI sudah hijau dan artefak APK/AAB berhasil dibuat, proses rilis ke pengguna tetap memerlukan pemeriksaan dan persetujuan manual pada:
     1. **Pengujian fisik di perangkat nyata (*Real Device QA*):** Memverifikasi izin runtime Android (notifikasi FCM, penyimpanan lokal), performa UI, dan tampilan di berbagai ukuran layar.
     2. **Verifikasi Signing & Konfigurasi Produksi:** Memastikan `applicationId`, release keystore produksi, `versionCode`/`versionName`, dan endpoint API/Firebase mengarah ke environment produksi.
     3. **Persetujuan Release Manager / Peer Review:** Meninjau *release notes*, memeriksa kepatuhan privasi/kebijakan Play Store, serta memberikan approval manual pada *GitHub Environment* sebelum AAB diunggah ke Google Play Console.

</blockquote>
</details>

