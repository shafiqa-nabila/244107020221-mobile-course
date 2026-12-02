import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campus_tasks_testing/data/repositories/fake_task_repository.dart';
import 'package:campus_tasks_testing/domain/models/task.dart';
import 'package:campus_tasks_testing/presentation/pages/task_page.dart';
import 'package:campus_tasks_testing/presentation/providers/task_providers.dart';

void main() {
  group('TaskPage Widget Tests (UI, Validasi & Interaksi Pengguna)', () {
    late FakeTaskRepository fakeRepository;

    setUp(() {
      fakeRepository = FakeTaskRepository();
    });

    Widget createTestWidget() {
      return ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(fakeRepository),
        ],
        child: const MaterialApp(
          home: TaskPage(),
        ),
      );
    }

    testWidgets('Uji UI 1: Tampilan awal saat daftar tugas kosong', (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // Verifikasi AppBar
      expect(find.text('Daftar Tugas Kuliah'), findsOneWidget);

      // Verifikasi teks empty state
      expect(find.byKey(const Key('empty_state_text')), findsOneWidget);
      expect(find.text('Belum ada tugas kuliah'), findsOneWidget);

      // Verifikasi FloatingActionButton hadir
      expect(find.byKey(const Key('add_task_fab')), findsOneWidget);
    });

    testWidgets('Uji UI 2: Validasi input tidak valid menampilkan pesan error pada dialog',
        (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // 1. Tekan tombol Tambah Tugas
      await tester.tap(find.byKey(const Key('add_task_fab')));
      await tester.pumpAndSettle();

      // 2. Dialog terbuka
      expect(find.text('Tambah Tugas Baru'), findsOneWidget);

      // 3. Tekan Simpan tanpa mengisi judul
      await tester.tap(find.byKey(const Key('save_task_button')));
      await tester.pumpAndSettle();

      // 4. Verifikasi pesan error validasi muncul
      expect(find.text('Judul tugas tidak boleh kosong'), findsOneWidget);

      // 5. Masukkan teks terlalu pendek (2 huruf)
      await tester.enterText(find.byKey(const Key('task_title_input')), 'PR');
      await tester.tap(find.byKey(const Key('save_task_button')));
      await tester.pumpAndSettle();

      // 6. Verifikasi pesan error batas minimal karakter
      expect(find.text('Judul tugas minimal 3 karakter'), findsOneWidget);
    });

    testWidgets('Uji UI 3: Tindakan pengguna berhasil menambahkan tugas ke daftar',
        (tester) async {
      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      // 1. Tekan FAB
      await tester.tap(find.byKey(const Key('add_task_fab')));
      await tester.pumpAndSettle();

      // 2. Isi judul valid
      await tester.enterText(
        find.byKey(const Key('task_title_input')),
        'Laporan Praktikum Week 12 QA',
      );
      await tester.pumpAndSettle();

      // 3. Tekan Simpan
      await tester.tap(find.byKey(const Key('save_task_button')));
      await tester.pumpAndSettle();

      // 4. Verifikasi tugas baru muncul di daftar
      expect(find.text('Laporan Praktikum Week 12 QA'), findsOneWidget);
      expect(find.text('0 / 1 Selesai'), findsOneWidget);
    });

    testWidgets('Uji UI 4: Interaksi Checkbox mengubah status tugas menjadi selesai',
        (tester) async {
      fakeRepository.seed([
        Task(
          id: 'task_1',
          title: 'Belajar Integration Test',
          dueDate: DateTime.now().add(const Duration(days: 1)),
          isCompleted: false,
        ),
      ]);

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('0 / 1 Selesai'), findsOneWidget);

      // Tekan checkbox untuk menyelesaikan tugas
      await tester.tap(find.byKey(const Key('task_checkbox_task_1')));
      await tester.pumpAndSettle();

      // Verifikasi status counter berubah
      expect(find.text('1 / 1 Selesai'), findsOneWidget);
    });

    testWidgets('Uji UI 5: Tampilan error muncul saat repository gagal memuat data',
        (tester) async {
      fakeRepository.shouldFail = true;

      await tester.pumpWidget(createTestWidget());
      await tester.pumpAndSettle();

      expect(find.textContaining('Terjadi kesalahan'), findsOneWidget);
      expect(find.byKey(const Key('retry_button')), findsOneWidget);
    });
  });
}
