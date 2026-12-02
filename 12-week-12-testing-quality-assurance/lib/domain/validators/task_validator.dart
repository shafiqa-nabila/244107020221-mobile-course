/// Validator bisnis murni untuk memastikan integritas input tugas
class TaskValidator {
  /// Validasi judul tugas
  static String? validateTitle(String? title) {
    if (title == null || title.isEmpty) {
      return 'Judul tugas tidak boleh kosong';
    }
    if (title.trim().isEmpty) {
      return 'Judul tugas tidak boleh hanya spasi';
    }
    if (title.trim().length < 3) {
      return 'Judul tugas minimal 3 karakter';
    }
    if (title.length > 100) {
      return 'Judul tugas maksimal 100 karakter';
    }
    return null;
  }

  /// Validasi tanggal batas waktu (deadline)
  static String? validateDueDate(DateTime? date, {DateTime? referenceDate}) {
    if (date == null) {
      return 'Batas waktu tugas wajib ditentukan';
    }
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDate = DateTime(date.year, date.month, date.day);

    if (targetDate.isBefore(today)) {
      return 'Batas waktu tidak boleh di masa lampau';
    }
    return null;
  }
}
