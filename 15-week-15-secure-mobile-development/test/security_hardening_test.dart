import 'package:campus_notify_security/security/log_redactor.dart';
import 'package:campus_notify_security/security/route_validator.dart';
import 'package:campus_notify_security/security/secure_api_client.dart';
import 'package:campus_notify_security/security/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

void main() {
  group('TokenStore & FakeTokenStore', () {
    test('simpan dan baca token akses/refresh', () async {
      final store = FakeTokenStore();
      await store.save('access-123', 'refresh-456');

      expect(await store.readAccess(), equals('access-123'));
      expect(await store.readRefresh(), equals('refresh-456'));
    });

    test('logout menghapus token', () async {
      final store = FakeTokenStore();
      await store.save('access', 'refresh');
      await store.clear();
      expect(await store.readAccess(), isNull);
      expect(await store.readRefresh(), isNull);
    });

    test('menolak penyimpanan token kosong', () async {
      final store = FakeTokenStore();
      expect(() => store.save('', 'refresh'), throwsArgumentError);
      expect(() => store.save('access', '   '), throwsArgumentError);
    });

    test('penanganan error saat pembacaan storage gagal', () async {
      final store = FakeTokenStore()..shouldFailOnRead = true;
      expect(() => store.readAccess(), throwsStateError);
    });
  });

  group('LogRedactor', () {
    test('menyamarkan token Bearer, JWT, API key, email, NIK, dan password',
        () {
      const rawLog =
          'Auth Bearer token_abc123 jwt=eyJhbGciOiJIUzI1NiJ9.aaa.bbb '
          'key=AIzaSyDummyKeyValue1234567890 password=rahasia '
          'user=mhs@kampus.ac.id nik=3507123456789012';
      final redacted = LogRedactor.redact(rawLog);

      expect(redacted, isNot(contains('token_abc123')));
      expect(redacted, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(redacted, isNot(contains('AIzaSyDummyKeyValue1234567890')));
      expect(redacted, isNot(contains('rahasia')));
      expect(redacted, isNot(contains('mhs@kampus.ac.id')));
      expect(redacted, isNot(contains('3507123456789012')));
      expect(redacted, contains('[TOKEN_REDACTED]'));
      expect(redacted, contains('[JWT_REDACTED]'));
      expect(redacted, contains('[API_KEY_REDACTED]'));
      expect(redacted, contains('[EMAIL_REDACTED]'));
      expect(redacted, contains('[NIK_REDACTED]'));
    });

    test('memetakan 401 dan 403 ke pesan ramah pengguna tanpa bocor detail',
        () {
      final err401 = DioException(
        requestOptions: RequestOptions(path: '/notes'),
        response: Response(
          requestOptions: RequestOptions(path: '/notes'),
          statusCode: 401,
        ),
        type: DioExceptionType.badResponse,
      );
      final err403 = DioException(
        requestOptions: RequestOptions(path: '/notes/other-user'),
        response: Response(
          requestOptions: RequestOptions(path: '/notes/other-user'),
          statusCode: 403,
        ),
        type: DioExceptionType.badResponse,
      );

      expect(LogRedactor.toSafeUserMessage(err401), contains('Sesi Anda'));
      expect(LogRedactor.toSafeUserMessage(err403), contains('Akses ditolak'));
    });
  });

  group('RouteValidator (Deep-Link Allowlist)', () {
    test('menerima route internal yang valid', () {
      expect(RouteValidator.sanitizeRoute({'route': '/'}), equals('/'));
      expect(
        RouteValidator.sanitizeRoute({'route': 'pengumuman/42'}),
        equals('/pengumuman/42'),
      );
    });

    test('menolak URL eksternal, skema javascript, dan path traversal', () {
      expect(
        RouteValidator.sanitizeRoute({'route': 'https://evil.example/phish'}),
        equals('/'),
      );
      expect(
        RouteValidator.sanitizeRoute({'route': 'javascript:alert(1)'}),
        equals('/'),
      );
      expect(
        RouteValidator.sanitizeRoute({'route': '/../admin/secrets'}),
        equals('/'),
      );
      expect(
        RouteValidator.sanitizeRoute({'route': '/pengumuman/abc'}),
        equals('/'),
      );
    });
  });

  group('SecureApiClient (HTTPS, Refresh & Uji Negatif 401/403)', () {
    test('menolak baseUrl HTTP tidak terenkripsi', () {
      final store = FakeTokenStore();
      expect(
        () => SecureApiClient(
          baseUrl: 'http://insecure.example.test',
          tokenStore: store,
          onRefreshToken: (_) async => null,
        ),
        throwsArgumentError,
      );
    });

    test('401 memperbarui token dan mengulang request tepat sekali', () async {
      final store = FakeTokenStore();
      await store.save('expired-access', 'valid-refresh');
      var callCount = 0;

      final dio = Dio(BaseOptions(baseUrl: 'https://api.campus.test'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        callCount++;
        if (options.headers['Authorization'] == 'Bearer new-access') {
          return ResponseBody.fromString('{"ok":true}', 200);
        }
        return ResponseBody.fromString('{"error":"expired"}', 401);
      });

      final client = SecureApiClient(
        baseUrl: 'https://api.campus.test',
        tokenStore: store,
        onRefreshToken: (_) async => 'new-access',
        customDio: dio,
      );

      final res = await client.dio.get('/notes');
      expect(res.statusCode, equals(200));
      expect(callCount, equals(2));
      expect(await store.readAccess(), equals('new-access'));
    });

    test(
      'token dicabut (refresh mengembalikan kosong/gagal) -> membersihkan sesi',
      () async {
        final store = FakeTokenStore();
        await store.save('revoked-access', 'revoked-refresh');

        final dio = Dio(BaseOptions(baseUrl: 'https://api.campus.test'));
        dio.httpClientAdapter = _StubAdapter(
          (_) async => ResponseBody.fromString('{"error":"revoked"}', 401),
        );

        final client = SecureApiClient(
          baseUrl: 'https://api.campus.test',
          tokenStore: store,
          onRefreshToken: (_) async => '',
          customDio: dio,
        );

        await expectLater(
            client.dio.get('/notes'), throwsA(isA<DioException>()));
        expect(await store.readAccess(), isNull);
        expect(await store.readRefresh(), isNull);
      },
    );

    test(
      'uji negatif 403 akses objek pengguna lain ditolak tanpa refresh',
      () async {
        final store = FakeTokenStore();
        await store.save('user-a-token', 'user-a-refresh');
        var refreshCalled = false;

        final dio = Dio(BaseOptions(baseUrl: 'https://api.campus.test'));
        dio.httpClientAdapter = _StubAdapter(
          (_) async => ResponseBody.fromString('{"error":"forbidden"}', 403),
        );

        final client = SecureApiClient(
          baseUrl: 'https://api.campus.test',
          tokenStore: store,
          onRefreshToken: (_) async {
            refreshCalled = true;
            return 'should-not-happen';
          },
          customDio: dio,
        );

        await expectLater(
          client.dio.get('/notes/user-b'),
          throwsA(
            isA<DioException>().having(
              (e) => e.response?.statusCode,
              'statusCode',
              equals(403),
            ),
          ),
        );
        expect(refreshCalled, isFalse);
      },
    );
  });
}
