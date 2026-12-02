import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:campus_tasks_testing/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Campus Tasks E2E Integration Test', () {
    testWidgets('Alur Utama: Tambah Tugas -> Centang Selesai -> Hapus Tugas',
        (tester) async {
      // 1. Jalankan aplikasi utama
      runApp(const CampusTasksApp());
      await tester.pumpAndSettle();

      // 2. Verifikasi tampilan awal (empty state)
      expect(find.text('Daftar Tugas Kuliah'), findsOneWidget);
      expect(find.text('Belum ada tugas kuliah'), findsOneWidget);

      // 3. Ketuk tombol FAB Tambah Tugas
      final fabFinder = find.byKey(const Key('add_task_fab'));
      expect(fabFinder, findsOneWidget);
      await tester.tap(fabFinder);
      await tester.pumpAndSettle();

      // 4. Masukkan judul tugas di dialog input
      final inputFinder = find.byKey(const Key('task_title_input'));
      expect(inputFinder, findsOneWidget);
      await tester.enterText(inputFinder, 'Proyek Akhir Mobile Testing Week 12');
      await tester.pumpAndSettle();

      // 5. Ketuk tombol Simpan
      final saveButtonFinder = find.byKey(const Key('save_task_button'));
      await tester.tap(saveButtonFinder);
      await tester.pumpAndSettle();

      // 6. Verifikasi tugas berhasil muncul di ListView
      expect(find.text('Proyek Akhir Mobile Testing Week 12'), findsOneWidget);
      expect(find.text('0 / 1 Selesai'), findsOneWidget);

      // 7. Ketuk Checkbox untuk menyelesaikan tugas
      final checkboxFinder = find.byType(Checkbox);
      expect(checkboxFinder, findsOneWidget);
      await tester.tap(checkboxFinder);
      await tester.pumpAndSettle();

      // 8. Verifikasi counter di AppBar berubah menjadi 1 / 1 Selesai
      expect(find.text('1 / 1 Selesai'), findsOneWidget);

      // 9. Ketuk tombol Delete untuk membersihkan tugas
      final deleteFinder = find.byIcon(Icons.delete_outline);
      expect(deleteFinder, findsOneWidget);
      await tester.tap(deleteFinder);
      await tester.pumpAndSettle();

      // 10. Verifikasi daftar kembali ke tampilan kosong (empty state)
      expect(find.text('Belum ada tugas kuliah'), findsOneWidget);
    });
  });
}
