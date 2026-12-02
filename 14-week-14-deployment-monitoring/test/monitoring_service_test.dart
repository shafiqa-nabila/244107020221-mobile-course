import 'package:campus_notify_beta/monitoring/monitoring_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class RecordingBackend implements MonitoringBackend {
  final List<({String name, Map<String, Object> parameters})> events = [];
  final List<({String error, String? reason, bool fatal})> errors = [];
  final List<String> messages = [];

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    events.add((name: name, parameters: parameters));
  }

  @override
  Future<void> recordError(
    Object exception,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) async {
    errors.add((error: exception.toString(), reason: reason, fatal: fatal));
  }

  @override
  Future<void> recordFlutterError(FlutterErrorDetails details) async {
    errors.add((
      error: details.exceptionAsString(),
      reason: 'flutter_error',
      fatal: true,
    ));
  }

  @override
  Future<void> logMessage(String message) async {
    messages.add(message);
  }
}

void main() {
  group('TelemetrySanitizer & MonitoringService Tests', () {
    late RecordingBackend backend;
    late MonitoringService service;

    setUp(() {
      backend = RecordingBackend();
      service = MonitoringService(backend: backend);
    });

    test('sanitizeText menyensor email, NIK, nomor telepon, dan token JWT', () {
      const raw = 'User mhs@kampus.ac.id NIK 3507123456789012 HP 081234567890 '
          'Bearer eyJhbGciOiJIUzI1NiJ9.payload.sig';
      final clean = TelemetrySanitizer.sanitizeText(raw);

      expect(clean, isNot(contains('mhs@kampus.ac.id')));
      expect(clean, isNot(contains('3507123456789012')));
      expect(clean, isNot(contains('081234567890')));
      expect(clean, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(clean, contains('[EMAIL_REDACTED]'));
      expect(clean, contains('[NIK_REDACTED]'));
      expect(clean, contains('[PHONE_REDACTED]'));
      expect(clean, contains('[TOKEN_REDACTED]'));
    });

    test('logNoteSearchEvent hanya mengirim metrik non-sensitif', () async {
      await service.logNoteSearchEvent(
        queryLength: 5,
        resultCount: 3,
        appVersion: '1.1.0-beta.1+2',
      );

      expect(backend.events, hasLength(1));
      final emitted = backend.events.first;
      expect(emitted.name, equals('note_search_performed'));
      expect(emitted.parameters['query_length'], equals(5));
      expect(emitted.parameters['result_count'], equals(3));
      expect(emitted.parameters.containsKey('query_text'), isFalse);
      expect(emitted.parameters.containsKey('email'), isFalse);
    });

    test('logCustomSafeEvent membuang parameter terlarang berisi PII',
        () async {
      await service.logCustomSafeEvent('beta_feedback', {
        'email': 'rahasia@kampus.ac.id',
        'nik': '1234567890123456',
        'token': 'secret-jwt',
        'category': 'notes',
      });

      final params = backend.events.first.parameters;
      expect(params.containsKey('email'), isFalse);
      expect(params.containsKey('nik'), isFalse);
      expect(params.containsKey('token'), isFalse);
      expect(params['category'], equals('notes'));
    });

    test('recordError menyensor PII sebelum diteruskan ke Crashlytics',
        () async {
      await service.recordError(
        Exception('Gagal auth untuk user fika@kampus.ac.id'),
        StackTrace.current,
        reason: 'Token Bearer abc.def.ghi kedaluwarsa',
        fatal: false,
      );

      expect(backend.errors, hasLength(1));
      expect(backend.errors.first.error, contains('[EMAIL_REDACTED]'));
      expect(backend.errors.first.error, isNot(contains('fika@kampus.ac.id')));
      expect(backend.errors.first.reason, contains('[TOKEN_REDACTED]'));
      expect(backend.errors.first.fatal, isFalse);
    });
  });
}
