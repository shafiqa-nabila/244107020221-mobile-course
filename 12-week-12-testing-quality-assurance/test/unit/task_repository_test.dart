import 'package:flutter_test/flutter_test.dart';
import 'package:campus_tasks_testing/data/repositories/fake_task_repository.dart';
import 'package:campus_tasks_testing/domain/models/task.dart';

void main() {
  group('FakeTaskRepository - Pengujian Dependensi Data (Success & Error)', () {
    late FakeTaskRepository repository;

    setUp(() {
      repository = FakeTaskRepository();
    });

    test('getTasks mengembalikan list tugas sukses saat shouldFail = false', () async {
      repository.seed([
        Task(
          id: '1',
          title: 'Tugas Mobile',
          dueDate: DateTime(2026, 12, 1),
        ),
      ]);

      final tasks = await repository.getTasks();
      expect(tasks.length, equals(1));
      expect(tasks.first.title, equals('Tugas Mobile'));
    });

    test('getTasks melempar Exception saat shouldFail = true (Simulasi Error)', () async {
      repository.shouldFail = true;

      expect(
        () => repository.getTasks(),
        throwsA(isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('Gagal memuat daftar tugas'),
        )),
      );
    });

    test('addTask menyimpan tugas baru ke penyimpanan lokal in-memory', () async {
      final newTask = Task(
        id: '2',
        title: 'Tugas Jaringan Komputer',
        dueDate: DateTime(2026, 12, 5),
      );

      final added = await repository.addTask(newTask);
      expect(added.id, equals('2'));

      final list = await repository.getTasks();
      expect(list.contains(newTask), isTrue);
    });

    test('toggleTaskStatus membalikkan status isCompleted tugas', () async {
      final task = Task(
        id: '3',
        title: 'Tugas Basis Data',
        dueDate: DateTime(2026, 12, 10),
        isCompleted: false,
      );
      await repository.addTask(task);

      final toggled = await repository.toggleTaskStatus('3');
      expect(toggled.isCompleted, isTrue);

      final toggledAgain = await repository.toggleTaskStatus('3');
      expect(toggledAgain.isCompleted, isFalse);
    });

    test('deleteTask menghapus tugas dari daftar', () async {
      final task = Task(
        id: '4',
        title: 'Tugas Kewirausahaan',
        dueDate: DateTime(2026, 12, 15),
      );
      await repository.addTask(task);

      await repository.deleteTask('4');
      final list = await repository.getTasks();
      expect(list.any((t) => t.id == '4'), isFalse);
    });
  });
}
