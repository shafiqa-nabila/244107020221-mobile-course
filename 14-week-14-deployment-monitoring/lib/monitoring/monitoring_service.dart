import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Jenis catatan telemetri lokal untuk inspeksi dan demonstrasi alternatif.
enum TelemetryType { analyticsEvent, crashError, breadcrumb }

/// Rekaman telemetri yang telah disanitasi.
class TelemetryRecord {
  final TelemetryType type;
  final String name;
  final Map<String, Object> details;
  final DateTime timestamp;

  const TelemetryRecord({
    required this.type,
    required this.name,
    required this.details,
    required this.timestamp,
  });
}

/// Kontrak backend monitoring agar dapat diuji secara terisolasi.
abstract class MonitoringBackend {
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  });

  Future<void> recordError(
    Object exception,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  });

  Future<void> recordFlutterError(FlutterErrorDetails details);

  Future<void> logMessage(String message);
}

/// Implementasi backend produksi menggunakan Firebase Crashlytics & Analytics.
class FirebaseMonitoringBackend implements MonitoringBackend {
  final FirebaseCrashlytics _crashlytics;
  final FirebaseAnalytics _analytics;

  FirebaseMonitoringBackend({
    FirebaseCrashlytics? crashlytics,
    FirebaseAnalytics? analytics,
  })  : _crashlytics = crashlytics ?? FirebaseCrashlytics.instance,
        _analytics = analytics ?? FirebaseAnalytics.instance;

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    await _analytics.logEvent(name: name, parameters: parameters);
  }

  @override
  Future<void> recordError(
    Object exception,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) async {
    await _crashlytics.recordError(
      exception,
      stack,
      reason: reason,
      fatal: fatal,
    );
  }

  @override
  Future<void> recordFlutterError(FlutterErrorDetails details) async {
    await _crashlytics.recordFlutterFatalError(details);
  }

  @override
  Future<void> logMessage(String message) async {
    await _crashlytics.log(message);
  }
}

/// Backend alternatif lokal saat Firebase belum dikonfigurasi pada perangkat/CI.
class LocalDemoMonitoringBackend implements MonitoringBackend {
  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {}

  @override
  Future<void> recordError(
    Object exception,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) async {}

  @override
  Future<void> recordFlutterError(FlutterErrorDetails details) async {}

  @override
  Future<void> logMessage(String message) async {}
}

/// Utility sanitasi untuk memastikan data sensitif tidak dikirim ke layanan monitoring.
class TelemetrySanitizer {
  static const Set<String> _forbiddenKeys = {
    'email',
    'phone',
    'nik',
    'token',
    'jwt',
    'password',
    'secret',
    'api_key',
    'fcm_token',
    'address',
    'note_title',
    'note_body',
    'query_text',
  };

  /// Menyaring pola PII dan kredensial dari string log / pesan error.
  static String sanitizeText(String input) {
    var result = input;
    result = result.replaceAll(
      RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
      'Bearer [TOKEN_REDACTED]',
    );
    result = result.replaceAll(
      RegExp(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+'),
      '[JWT_REDACTED]',
    );
    result = result.replaceAll(
      RegExp(r'AIza[0-9A-Za-z\-_]{20,}'),
      '[API_KEY_REDACTED]',
    );
    result = result.replaceAll(
      RegExp(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}'),
      '[EMAIL_REDACTED]',
    );
    result = result.replaceAll(RegExp(r'\b\d{16}\b'), '[NIK_REDACTED]');
    result = result.replaceAll(
      RegExp(r'(\+62|62|0)8[1-9][0-9]{6,10}'),
      '[PHONE_REDACTED]',
    );
    return result;
  }

  /// Menghapus key terlarang dan menyaring nilai string pada parameter Analytics.
  static Map<String, Object> sanitizeParams(Map<String, Object> raw) {
    final clean = <String, Object>{};
    raw.forEach((key, value) {
      if (_forbiddenKeys.contains(key.toLowerCase())) {
        return;
      }
      if (value is String) {
        clean[key] = sanitizeText(value);
      } else {
        clean[key] = value;
      }
    });
    return clean;
  }
}

/// Service terpusat untuk Crashlytics & Analytics yang aman privasi.
class MonitoringService extends ChangeNotifier {
  final MonitoringBackend _backend;
  final bool isFirebaseConnected;
  final List<TelemetryRecord> _records = [];

  MonitoringService({
    required MonitoringBackend backend,
    this.isFirebaseConnected = false,
  }) : _backend = backend;

  List<TelemetryRecord> get records => List.unmodifiable(_records);

  /// Mencatat satu event Analytics non-sensitif: pencarian catatan.
  /// Hanya mengirim metrik agregat tanpa teks query ataupun isi catatan.
  Future<void> logNoteSearchEvent({
    required int queryLength,
    required int resultCount,
    String appVersion = '1.1.0-beta.1+2',
  }) async {
    final safeParams = TelemetrySanitizer.sanitizeParams({
      'query_length': queryLength,
      'result_count': resultCount,
      'app_version': appVersion,
      'screen': 'notes_list',
    });

    await _backend.logEvent(
      name: 'note_search_performed',
      parameters: safeParams,
    );

    _appendRecord(
      TelemetryRecord(
        type: TelemetryType.analyticsEvent,
        name: 'note_search_performed',
        details: safeParams,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Mencatat custom event umum dengan penyaringan otomatis parameter PII.
  Future<void> logCustomSafeEvent(
    String name,
    Map<String, Object> parameters,
  ) async {
    final safeParams = TelemetrySanitizer.sanitizeParams(parameters);
    await _backend.logEvent(name: name, parameters: safeParams);
    _appendRecord(
      TelemetryRecord(
        type: TelemetryType.analyticsEvent,
        name: name,
        details: safeParams,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Mencatat breadcrumb diagnostik yang telah disanitasi.
  Future<void> logBreadcrumb(String message) async {
    final safeMessage = TelemetrySanitizer.sanitizeText(message);
    await _backend.logMessage(safeMessage);
    _appendRecord(
      TelemetryRecord(
        type: TelemetryType.breadcrumb,
        name: 'crashlytics_breadcrumb',
        details: {'message': safeMessage},
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Mencatat error non-fatal maupun fatal ke Crashlytics dengan sanitasi konteks.
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    String? reason,
    bool fatal = false,
  }) async {
    final safeErrorMessage = TelemetrySanitizer.sanitizeText(error.toString());
    final safeReason =
        reason != null ? TelemetrySanitizer.sanitizeText(reason) : null;

    await _backend.recordError(
      Exception(safeErrorMessage),
      stack,
      reason: safeReason,
      fatal: fatal,
    );

    _appendRecord(
      TelemetryRecord(
        type: TelemetryType.crashError,
        name: fatal ? 'fatal_crash_recorded' : 'non_fatal_error_recorded',
        details: {
          'error': safeErrorMessage,
          if (safeReason != null) 'reason': safeReason,
          'fatal': fatal,
        },
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> recordFlutterError(FlutterErrorDetails details) async {
    final safeSummary = TelemetrySanitizer.sanitizeText(
      details.exceptionAsString(),
    );
    await _backend.recordFlutterError(details);
    _appendRecord(
      TelemetryRecord(
        type: TelemetryType.crashError,
        name: 'flutter_framework_error',
        details: {'error': safeSummary, 'fatal': true},
        timestamp: DateTime.now(),
      ),
    );
  }

  void _appendRecord(TelemetryRecord record) {
    _records.insert(0, record);
    notifyListeners();
  }

  void clearRecords() {
    _records.clear();
    notifyListeners();
  }
}
