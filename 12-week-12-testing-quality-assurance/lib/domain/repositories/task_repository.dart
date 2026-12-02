import '../models/task.dart';

/// Kontrak repository untuk abstraksi akses data tugas
abstract class TaskRepository {
  Future<List<Task>> getTasks();
  Future<Task> addTask(Task task);
  Future<Task> toggleTaskStatus(String id);
  Future<void> deleteTask(String id);
}
