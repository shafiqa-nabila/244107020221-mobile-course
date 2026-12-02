import '../../domain/models/task.dart';
import '../../domain/repositories/task_repository.dart';

/// Fake repository untuk pengujian dependensi (Unit, Widget, & Integration Tests)
class FakeTaskRepository implements TaskRepository {
  final List<Task> _tasks;
  bool shouldFail;
  Duration simulatedDelay;

  FakeTaskRepository({
    List<Task>? initialTasks,
    this.shouldFail = false,
    this.simulatedDelay = Duration.zero,
  }) : _tasks = initialTasks != null ? List.from(initialTasks) : [];

  @override
  Future<List<Task>> getTasks() async {
    if (simulatedDelay > Duration.zero) {
      await Future.delayed(simulatedDelay);
    }
    if (shouldFail) {
      throw Exception('Gagal memuat daftar tugas dari server');
    }
    return List.unmodifiable(_tasks);
  }

  @override
  Future<Task> addTask(Task task) async {
    if (simulatedDelay > Duration.zero) {
      await Future.delayed(simulatedDelay);
    }
    if (shouldFail) {
      throw Exception('Gagal menyimpan tugas baru');
    }
    _tasks.add(task);
    return task;
  }

  @override
  Future<Task> toggleTaskStatus(String id) async {
    if (simulatedDelay > Duration.zero) {
      await Future.delayed(simulatedDelay);
    }
    if (shouldFail) {
      throw Exception('Gagal memperbarui status tugas');
    }
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index == -1) {
      throw Exception('Tugas dengan ID $id tidak ditemukan');
    }
    final updated = _tasks[index].copyWith(
      isCompleted: !_tasks[index].isCompleted,
    );
    _tasks[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteTask(String id) async {
    if (simulatedDelay > Duration.zero) {
      await Future.delayed(simulatedDelay);
    }
    if (shouldFail) {
      throw Exception('Gagal menghapus tugas');
    }
    _tasks.removeWhere((t) => t.id == id);
  }

  void seed(List<Task> tasks) {
    _tasks.clear();
    _tasks.addAll(tasks);
  }

  void clear() {
    _tasks.clear();
  }
}
