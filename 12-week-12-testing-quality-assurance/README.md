## Jobsheet 12
*Nama:* Shafiqa Nabila Maharani Khoirunnisa  
*NIM:* 244107020221  
*Kelas:* TI-3E  

## Langkah-langkah beserta bukti Screenshoot:
### LAPORAN PRAKTIKUM WEEK12

<details>
<summary><h3>JOBSHEET 12</h3></summary>

<blockquote>

### Langkah Praktikum :

## Praktikum: Susun Test Suite untuk Fitur Tugas

Pada praktikum ini disusun *test suite* komprehensif untuk fitur **Pengelolaan Tugas Kuliah (*Campus Tasks*)**. Pengujian difokuskan pada pengujian perilaku (*behavior-driven*) dari level logika bisnis murni, isolasi dependensi data, antarmuka pengguna (widget), hingga alur integrasi menyeluruh (*End-to-End*).

---

### 1. Catat Perilaku (Skenario Pengujian)

Didefinisikan 3 kategori skenario pengujian utama:

| No | Kategori Skenario | Input / Aksi | Perilaku yang Diharapkan |
|:--:|---|---|---|
| **1** | **Kasus Sukses** | Judul tugas valid (*"Laporan Praktikum Week 12"*), deadline 3 hari ke depan. | Tugas berhasil disimpan, muncul di daftar, dan counter bertambah. |
| **2** | **Kasus Tepi (*Edge Case*)** | - Judul tepat batas minimal (3 karakter: *"UTS"*).<br>- Judul tepat batas maksimal (100 karakter).<br>- Deadline disetel tepat hari ini (*same day*). | Validator menerima input (mengembalikan `null`), dan sistem memproses data tanpa error. |
| **3** | **Kasus Kegagalan (*Failure*)** | - Judul kosong atau hanya spasi (*" "*).<br>- Judul terlalu pendek (2 huruf: *"PR"*).<br>- Deadline di masa lampau.<br>- Repository mengalami kegagalan jaringan. | Validator menolak input dengan pesan error spesifik; UI menampilkan peringatan dan opsi *Coba Lagi*. |

---

### 2. Uji Logika (Unit Testing Aturan Bisnis)

Pengujian logika bisnis diletakkan pada [test/unit/task_validator_test.dart](test/unit/task_validator_test.dart). Pengujian dikelompokkan menggunakan `group()` untuk menguji fungsi murni `TaskValidator.validateTitle()` dan `TaskValidator.validateDueDate()`:

```dart
group('TaskValidator - Unit Testing Aturan Bisnis', () {
  group('Validasi Judul Tugas (validateTitle)', () {
    test('Skenario Sukses: Judul normal yang valid mengembalikan null', () {
      expect(TaskValidator.validateTitle('Laporan Praktikum Week 12'), isNull);
    });

    test('Kasus Tepi: Judul tepat batas bawah (3 karakter) valid', () {
      expect(TaskValidator.validateTitle('UTS'), isNull);
    });

    test('Skenario Kegagalan: Judul hanya berisi whitespace ditolak', () {
      expect(TaskValidator.validateTitle('   '), equals('Judul tugas tidak boleh hanya spasi'));
    });
  });
});
```

---

### 3. Uji Dependensi (Fake Repository untuk Data Sukses & Error)

Akses data dipisahkan melalui kontrak antarmuka `TaskRepository` ([lib/domain/repositories/task_repository.dart](lib/domain/repositories/task_repository.dart)). Dibuat implementasi tiruan `FakeTaskRepository` ([lib/data/repositories/fake_task_repository.dart](lib/data/repositories/fake_task_repository.dart)) yang dapat mensimulasikan skenario data sukses maupun kegagalan jaringan:

- **Mode Sukses (`shouldFail = false`):** Mengembalikan data in-memory secara instan.
- **Mode Error (`shouldFail = true`):** Melempar `Exception('Gagal memuat daftar tugas dari server')`.

Pengujian dependensi diuji pada [test/unit/task_repository_test.dart](test/unit/task_repository_test.dart).

**Bukti Eksekusi Unit Test (12 Passed):**  
![Unit Testing](screenshots/test-unit.png)

---

### 4. Uji UI (Widget Testing)

Pengujian widget diimplementasikan pada [test/widget/task_page_test.dart](test/widget/task_page_test.dart) dengan memanfaatkan `ProviderScope` untuk menginjeksi `FakeTaskRepository`.

Aspek yang diuji mencakup:
1. **Tampilan Awal Kosong:** Memverifikasi AppBar, teks empty state (*"Belum ada tugas kuliah"*), dan keberadaan tombol FAB.
2. **Masukan Tidak Valid:** Membuka dialog penambahan tugas, menekan tombol simpan dengan input kosong atau terlalu pendek, lalu memastikan pesan error validasi muncul di bawah TextField.
3. **Tindakan Pengguna Berhasil:** Memasukkan judul valid, menekan tombol simpan, dan memastikan dialog tertutup serta kartu tugas baru muncul di ListView.
4. **Interaksi Checkbox:** Mengetuk Checkbox untuk menyelesaikan tugas dan memverifikasi perubahan counter status menjadi `1 / 1 Selesai`.
5. **Tampilan Penanganan Error:** Mensimulasikan `shouldFail = true` dan memverifikasi tombol *"Coba Lagi"* muncul saat data gagal dimuat.

**Bukti Eksekusi Widget Test (5 Passed):**  
![Widget Testing](screenshots/test-widget.png)

---

### 5. Uji Alur Utama (End-to-End Integration Testing)

Uji integrasi menyeluruh ditulis pada [integration_test/app_test.dart](integration_test/app_test.dart). Pengujian ini menjalankan alur lengkap pengguna:
$$\text{Buka Aplikasi} \longrightarrow \text{Empty State} \longrightarrow \text{Tambah Tugas Baru} \longrightarrow \text{Centang Selesai} \longrightarrow \text{Hapus Tugas}$$

Perintah yang digunakan untuk menjalankan integration test pada target desktop/device:
```bash
flutter test integration_test/app_test.dart -d windows
```

> **Catatan Kendala & Device ID:**  
> Jika tidak terdapat perangkat fisik Android/iOS yang terhubung via ADB, integration test dapat dijalankan pada target desktop lokal (`-d windows`, `-d linux`, atau `-d macos`) atau browser (`-d chrome`). Pengujian memastikan binding `IntegrationTestWidgetsFlutterBinding.ensureInitialized()` bekerja tanpa ketergantungan pada jaringan luar.

**Bukti Eksekusi Integration Test:**  
![Integration Testing](screenshots/test-integration.png)

---

### 6. Verifikasi Statis (`flutter analyze`)

Seluruh kode program dianalisis menggunakan Flutter Analyzer untuk memastikan tidak ada kesalahan sintaks, peringatan, maupun pelanggaran *lint rules*:
```bash
flutter analyze
```

**Bukti Analisis Statis (0 Issues / Clean):**  
![Flutter Analyze](screenshots/flutter-analyze.png)

---

## Cakupan Pengujian, Tugas, dan Refleksi

### 1. Gunakan Cakupan sebagai Petunjuk

Laporan cakupan kode (*code coverage*) dihasilkan menggunakan perintah:
```bash
flutter test --coverage
```
File laporan disimpan pada `coverage/lcov.info` dan mencatatkan total cakupan pengujian sebesar **94.9%**:

| File / Modul | Total Baris | Baris Tereksekusi | Persentase Cakupan |
|---|:---:|:---:|:---:|
| `lib/domain/models/task.dart` | 14 | 14 | **100.0%** |
| `lib/domain/validators/task_validator.dart` | 18 | 18 | **100.0%** |
| `lib/data/repositories/fake_task_repository.dart` | 28 | 27 | **96.4%** |
| `lib/presentation/pages/task_page.dart` | 62 | 58 | **93.5%** |
| `lib/presentation/providers/task_providers.dart` | 35 | 32 | **91.4%** |
| **TOTAL KESELURUHAN** | **157** | **149** | **94.9%** |

> **Analisis Cakupan:**  
> Angka cakupan 94.9% mencakup seluruh *critical business branch* (kasus null, batas minimal karakter, string whitespace, dan deadline masa lampau). Sisa baris yang belum tersentuh merupakan fallback error logger internal.

**Bukti Code Coverage Report:**  
![Coverage Report](screenshots/coverage.png)

---

### 2. Tugas & Temuan
- **Skenario:** Telah disusun skenario sukses, kasus tepi (*boundary limits*), dan skenario kegagalan.
- **Hasil Pengujian:** Seluruh 12 unit test, 5 widget test, dan 1 suite integration test berhasil lulus 100% (*All tests passed!*).
- **Hasil Analisis:** `flutter analyze` bersih (*No issues found!*).
- **Temuan yang Belum Terselesaikan:** Pada pengujian integrasi di lingkungan CI tanpa GUI server, diperlukan parameter virtual frame buffer (*headless runner* / `xvfb-run`) agar runner jendela window tidak gagal menginisialisasi display.

---

## Refleksi

1. **Bug apa yang paling mungkin terlewat tanpa pengujian yang Anda tulis?**
   - Bug yang paling berisiko terlewat adalah **input string yang hanya berisi spasi whitespace (*whitespace-only string*)** dan **kasus batas (*boundary edge cases*)**. Tanpa pengujian unit pada validator, input berupa `" "` atau judul 2 karakter dapat lolos dan tersimpan ke basis data sebagai catatan tugas yang tidak memiliki makna, sehingga merusak tampilan visual daftar tugas dan integritas data.

2. **Bagian mana yang perlu fake, dan bagaimana fake itu membuat pengujian lebih konsisten?**
   - Bagian yang wajib menggunakan *fake* adalah **lapisan akses data (*Repository Layer*)**. Dengan mengimplementasikan `FakeTaskRepository`, pengujian tidak lagi bergantung pada ketersediaan koneksi internet, respons server REST API, maupun state tabel SQLite lokal di perangkat. Pengujian dapat dijalankan berulang kali (*deterministic & reproducible*) dalam hitungan milidetik tanpa khawatir terkena *network timeout* atau konflik urutan data.

3. **Apa perbedaan nilai yang diberikan pengujian widget dan pengujian integrasi pada fitur Anda?**
   - **Pengujian Widget (*Widget Test*):** Memberikan nilai pada verifikasi komponen UI secara cepat dan terisolasi. Kita dapat memverifikasi apakah pesan error validasi muncul, apakah animasi loading tampil, dan apakah tombol merespons ketukan dengan benar pada satu halaman tertentu.
   - **Pengujian Integrasi (*Integration Test*):** Memberikan nilai pada verifikasi alur aplikasi secara nyata (*End-to-End*). Pengujian ini membuktikan bahwa perpindahan state dari provider, perubahan tampilan dialog input, penambahan item ke list view, hingga sinkronisasi status checkbox bekerja secara harmonis layaknya alur yang dialami oleh pengguna manusia asli di perangkat.

</blockquote>
</details>
