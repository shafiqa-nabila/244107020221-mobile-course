import 'package:flutter_test/flutter_test.dart';
import 'package:campus_tasks_testing/domain/validators/task_validator.dart';

void main() {
  group('TaskValidator - Unit Testing Aturan Bisnis', () {
    group('Validasi Judul Tugas (validateTitle)', () {
      test('Skenario Sukses: Judul normal yang valid mengembalikan null', () {
        final result = TaskValidator.validateTitle('Laporan Praktikum Week 12');
        expect(result, isNull);
      });

      test('Kasus Tepi (Edge Case): Judul tepat batas bawah (3 karakter) valid', () {
        final result = TaskValidator.validateTitle('UTS');
        expect(result, isNull);
      });

      test('Kasus Tepi (Edge Case): Judul tepat batas atas (100 karakter) valid', () {
        final exact100 = 'A' * 100;
        final result = TaskValidator.validateTitle(exact100);
        expect(result, isNull);
      });

      test('Skenario Kegagalan: Judul null mengembalikan pesan error', () {
        final result = TaskValidator.validateTitle(null);
        expect(result, equals('Judul tugas tidak boleh kosong'));
      });

      test('Skenario Kegagalan: Judul string kosong mengembalikan pesan error', () {
        final result = TaskValidator.validateTitle('');
        expect(result, equals('Judul tugas tidak boleh kosong'));
      });

      test('Skenario Kegagalan: Judul hanya berisi spasi whitespace ditolak', () {
        final result = TaskValidator.validateTitle('     ');
        expect(result, equals('Judul tugas tidak boleh hanya spasi'));
      });

      test('Skenario Kegagalan: Judul kurang dari 3 karakter ditolak', () {
        final result = TaskValidator.validateTitle('PR');
        expect(result, equals('Judul tugas minimal 3 karakter'));
      });

      test('Skenario Kegagalan: Judul melebihi 100 karakter ditolak', () {
        final over100 = 'A' * 101;
        final result = TaskValidator.validateTitle(over100);
        expect(result, equals('Judul tugas maksimal 100 karakter'));
      });
    });

    group('Validasi Batas Waktu / Deadline (validateDueDate)', () {
      final now = DateTime(2026, 11, 25);

      test('Skenario Sukses: Tanggal di masa depan valid', () {
        final futureDate = DateTime(2026, 11, 28);
        final result = TaskValidator.validateDueDate(futureDate, referenceDate: now);
        expect(result, isNull);
      });

      test('Kasus Tepi (Edge Case): Tanggal hari ini (same day) tetap valid', () {
        final sameDay = DateTime(2026, 11, 25, 23, 59);
        final result = TaskValidator.validateDueDate(sameDay, referenceDate: now);
        expect(result, isNull);
      });

      test('Skenario Kegagalan: Tanggal di masa lampau ditolak', () {
        final pastDate = DateTime(2026, 11, 20);
        final result = TaskValidator.validateDueDate(pastDate, referenceDate: now);
        expect(result, equals('Batas waktu tidak boleh di masa lampau'));
      });

      test('Skenario Kegagalan: Tanggal null ditolak', () {
        final result = TaskValidator.validateDueDate(null);
        expect(result, equals('Batas waktu tugas wajib ditentukan'));
      });
    });
  });
}
