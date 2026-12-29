import 'package:dio/dio.dart';

/// Utilitas untuk menyamarkan data sensitif pada log dan pesan error.
class LogRedactor {
  static String redact(String raw) {
    var sanitized = raw;
    sanitized = sanitized.replaceAll(
      RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
      'Bearer [TOKEN_REDACTED]',
    );
    sanitized = sanitized.replaceAll(
      RegExp(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+'),
      '[JWT_REDACTED]',
    );
    sanitized = sanitized.replaceAll(
      RegExp(r'AIza[0-9A-Za-z\-_]{20,}'),
      '[API_KEY_REDACTED]',
    );
    sanitized = sanitized.replaceAll(
      RegExp(
        r'(password|passwd|secret|token)\s*[:=]\s*\S+',
        caseSensitive: false,
      ),
      r'$1=[REDACTED]',
    );
    sanitized = sanitized.replaceAll(
      RegExp(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}'),
      '[EMAIL_REDACTED]',
    );
    sanitized = sanitized.replaceAll(RegExp(r'\b\d{16}\b'), '[NIK_REDACTED]');
    return sanitized;
  }

  /// Mengubah error mentah menjadi pesan aman untuk UI tanpa detail internal.
  static String toSafeUserMessage(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      if (status == 401) {
        return 'Sesi Anda telah berakhir. Silakan login kembali.';
      }
      if (status == 403) {
        return 'Akses ditolak. Anda tidak memiliki izin untuk sumber daya ini.';
      }
      if (status == 404) {
        return 'Data yang diminta tidak ditemukan.';
      }
      if (status != null && status >= 500) {
        return 'Layanan sedang bermasalah. Silakan coba beberapa saat lagi.';
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return 'Koneksi timeout. Periksa jaringan Anda lalu coba lagi.';
      }
      return 'Permintaan jaringan gagal diproses.';
    }
    if (error is ArgumentError || error is FormatException) {
      return 'Input tidak valid. Periksa kembali data yang dimasukkan.';
    }
    return 'Terjadi kesalahan sistem. Silakan coba kembali.';
  }
}

