import 'package:campus_notify_beta/features/beta_monitoring_page.dart';
import 'package:campus_notify_beta/monitoring/monitoring_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BetaMonitoringPage Widget Tests', () {
    late MonitoringService service;

    setUp(() {
      service = MonitoringService(backend: LocalDemoMonitoringBackend());
    });

    testWidgets('Menampilkan metadata kandidat beta dan status demo lokal', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: BetaMonitoringPage(monitoringService: service)),
      );

      expect(find.text('Kandidat Beta: campus_notify'), findsOneWidget);
      expect(find.text('Versi / Build: 1.1.0-beta.1+2'), findsOneWidget);
      expect(find.byKey(const Key('empty_telemetry_text')), findsOneWidget);
    });

    testWidgets(
      'Menekan tombol Analytics mencatat event note_search_performed',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(home: BetaMonitoringPage(monitoringService: service)),
        );

        await tester.tap(find.byKey(const Key('trigger_analytics_button')));
        await tester.pumpAndSettle();

        expect(find.text('note_search_performed'), findsOneWidget);
        expect(find.byKey(const Key('empty_telemetry_text')), findsNothing);
      },
    );

    testWidgets(
      'Menekan tombol Error Non-Fatal mencatat error dengan PII teredaksi',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(home: BetaMonitoringPage(monitoringService: service)),
        );

        await tester.tap(find.byKey(const Key('trigger_non_fatal_button')));
        await tester.pumpAndSettle();

        expect(find.text('non_fatal_error_recorded'), findsOneWidget);
        expect(find.textContaining('[EMAIL_REDACTED]'), findsOneWidget);
        expect(find.textContaining('[NIK_REDACTED]'), findsOneWidget);
        expect(find.textContaining('mhs@kampus.ac.id'), findsNothing);
      },
    );
  });
}

