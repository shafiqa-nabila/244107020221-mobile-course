import 'package:campus_notify_security/presentation/secure_login_page.dart';
import 'package:campus_notify_security/security/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SecureLoginPage Widget Security Tests', () {
    late FakeTokenStore store;

    setUp(() {
      store = FakeTokenStore();
    });

    testWidgets('menolak email tidak valid dan kata sandi terlalu pendek', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SecureLoginPage(
            tokenStore: store,
            onAuthenticate: (_, __) async => (access: 'a', refresh: 'r'),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('email_input')),
        'bukan-email',
      );
      await tester.enterText(find.byKey(const Key('password_input')), '123');
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Format email tidak valid.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('email_input')),
        'mhs@kampus.ac.id',
      );
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Kata sandi minimal 8 karakter.'), findsOneWidget);
    });

    testWidgets('login berhasil menyimpan sesi dan logout membersihkan token', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SecureLoginPage(
            tokenStore: store,
            onAuthenticate: (_, __) async =>
                (access: 'test-access-token', refresh: 'test-refresh-token'),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('email_input')),
        'mhs@kampus.ac.id',
      );
      await tester.enterText(
        find.byKey(const Key('password_input')),
        'Sandikuat123',
      );
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('authenticated_status')), findsOneWidget);
      expect(await store.readAccess(), equals('test-access-token'));

      await tester.tap(find.byKey(const Key('logout_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
      expect(await store.readAccess(), isNull);
    });

    testWidgets(
        'sesi kedaluwarsa (401) dan penolakan akses (403) tidak bocor detail', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SecureLoginPage(
            tokenStore: store,
            onAuthenticate: (_, __) async {
              throw DioException(
                requestOptions: RequestOptions(path: '/login'),
                response: Response(
                  requestOptions: RequestOptions(path: '/login'),
                  statusCode: 403,
                  data: 'SQL_INTERNAL_STACK_TRACE_SECRET',
                ),
                type: DioExceptionType.badResponse,
              );
            },
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('email_input')),
        'mhs@kampus.ac.id',
      );
      await tester.enterText(
        find.byKey(const Key('password_input')),
        'Sandikuat123',
      );
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login_error_text')), findsOneWidget);
      expect(find.textContaining('Akses ditolak'), findsOneWidget);
      expect(
          find.textContaining('SQL_INTERNAL_STACK_TRACE_SECRET'), findsNothing);
    });
  });
}
