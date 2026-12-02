import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/task.dart';
import '../../domain/validators/task_validator.dart';
import '../providers/task_providers.dart';

class TaskPage extends ConsumerWidget {
  const TaskPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(tasksNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Tugas Kuliah'),
        actions: [
          tasksAsync.maybeWhen(
            data: (tasks) {
              final done = tasks.where((t) => t.isCompleted).length;
              return Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$done / ${tasks.length} Selesai',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: tasksAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(key: Key('loading_indicator')),
        ),
        error: (err, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                'Terjadi kesalahan: ${err.toString().replaceAll("Exception: ", "")}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                key: const Key('retry_button'),
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
                onPressed: () => ref.read(tasksNotifierProvider.notifier).refresh(),
              ),
            ],
          ),
        ),
        data: (tasks) {
          if (tasks.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.assignment_turned_in_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'Belum ada tugas kuliah',
                    key: Key('empty_state_text'),
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tekan tombol + untuk menambahkan tugas baru.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            key: const Key('task_list_view'),
            padding: const EdgeInsets.all(12),
            itemCount: tasks.length,
            itemBuilder: (context, index) {
              final task = tasks[index];
              return Card(
                key: Key('task_card_${task.id}'),
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: ListTile(
                  leading: Checkbox(
                    key: Key('task_checkbox_${task.id}'),
                    value: task.isCompleted,
                    onChanged: (_) {
                      ref.read(tasksNotifierProvider.notifier).toggleTask(task.id);
                    },
                  ),
                  title: Text(
                    task.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                      color: task.isCompleted ? Colors.grey : null,
                    ),
                  ),
                  subtitle: Text(
                    'Deadline: ${task.dueDate.day}/${task.dueDate.month}/${task.dueDate.year}',
                    style: TextStyle(
                      fontSize: 12,
                      color: task.isCompleted ? Colors.grey : Colors.black54,
                    ),
                  ),
                  trailing: IconButton(
                    key: Key('task_delete_${task.id}'),
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                    onPressed: () {
                      ref.read(tasksNotifierProvider.notifier).deleteTask(task.id);
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_task_fab'),
        onPressed: () => _showAddTaskDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Tugas'),
      ),
    );
  }

  void _showAddTaskDialog(BuildContext context, WidgetRef ref) {
    final titleController = TextEditingController();
    String? validationError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Tambah Tugas Baru'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  key: const Key('task_title_input'),
                  controller: titleController,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Judul Tugas',
                    hintText: 'Contoh: Laporan Praktikum Mobile',
                    errorText: validationError,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                key: const Key('save_task_button'),
                onPressed: () {
                  final input = titleController.text;
                  final error = TaskValidator.validateTitle(input);
                  if (error != null) {
                    setState(() => validationError = error);
                    return;
                  }

                  ref.read(tasksNotifierProvider.notifier).addTask(
                        title: input,
                        dueDate: DateTime.now().add(const Duration(days: 3)),
                      );
                  Navigator.pop(ctx);
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }
}
