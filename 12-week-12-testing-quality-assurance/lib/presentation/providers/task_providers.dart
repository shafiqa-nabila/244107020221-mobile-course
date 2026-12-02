import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/fake_task_repository.dart';
import '../../domain/models/task.dart';
import '../../domain/repositories/task_repository.dart';

/// Provider repository tugas (dapat di-override pada pengujian)
final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return FakeTaskRepository();
});

/// Notifier untuk mengelola state asynchronous dari daftar tugas
class TasksNotifier extends AsyncNotifier<List<Task>> {
  @override
  Future<List<Task>> build() async {
    final repo = ref.watch(taskRepositoryProvider);
    return await repo.getTasks();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(taskRepositoryProvider);
      return await repo.getTasks();
    });
  }

  Future<void> addTask({
    required String title,
    String description = '',
    required DateTime dueDate,
    TaskPriority priority = TaskPriority.medium,
  }) async {
    final currentTasks = state.value ?? [];
    final newTask = Task(
      id: 'task_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      description: description.trim(),
      dueDate: dueDate,
      priority: priority,
    );

    // Optimistic update
    state = AsyncValue.data([...currentTasks, newTask]);

    try {
      final repo = ref.read(taskRepositoryProvider);
      await repo.addTask(newTask);
    } catch (e, stack) {
      // Revert jika gagal
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> toggleTask(String id) async {
    final currentTasks = state.value ?? [];
    state = AsyncValue.data(
      currentTasks.map((t) {
        if (t.id == id) return t.copyWith(isCompleted: !t.isCompleted);
        return t;
      }).toList(),
    );

    try {
      final repo = ref.read(taskRepositoryProvider);
      await repo.toggleTaskStatus(id);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> deleteTask(String id) async {
    final currentTasks = state.value ?? [];
    state = AsyncValue.data(
      currentTasks.where((t) => t.id != id).toList(),
    );

    try {
      final repo = ref.read(taskRepositoryProvider);
      await repo.deleteTask(id);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

final tasksNotifierProvider =
    AsyncNotifierProvider<TasksNotifier, List<Task>>(TasksNotifier.new);
