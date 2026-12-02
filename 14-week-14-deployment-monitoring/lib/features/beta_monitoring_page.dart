import 'package:flutter/material.dart';
import '../monitoring/monitoring_service.dart';

class BetaMonitoringPage extends StatefulWidget {
  final MonitoringService monitoringService;

  const BetaMonitoringPage({super.key, required this.monitoringService});

  @override
  State<BetaMonitoringPage> createState() => _BetaMonitoringPageState();
}

class _BetaMonitoringPageState extends State<BetaMonitoringPage> {
  @override
  void initState() {
    super.initState();
    widget.monitoringService.addListener(_onTelemetryChanged);
  }

  @override
  void dispose() {
    widget.monitoringService.removeListener(_onTelemetryChanged);
    super.dispose();
  }

  void _onTelemetryChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _emitAnalyticsEvent() async {
    await widget.monitoringService.logNoteSearchEvent(
      queryLength: 7,
      resultCount: 2,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Event non-sensitif "note_search_performed" berhasil dicatat.',
        ),
      ),
    );
  }

  Future<void> _emitSanitizedNonFatalError() async {
    // Simulasi error yang mengandung PII untuk membuktikan redaksi otomatis
    const simulatedError =
        'SyncException: gagal sinkronisasi user mhs@kampus.ac.id '
        'dengan NIK 3507123456789012 dan header Bearer eyJhbGciOiJIUzI1NiJ9.abc.xyz';

    await widget.monitoringService.recordError(
      Exception(simulatedError),
      StackTrace.current,
      reason: 'Simulasi error sinkronisasi dengan sanitasi log',
      fatal: false,
    );
  }

  Future<void> _emitSimulatedFatalCrash() async {
    await widget.monitoringService.recordError(
      StateError('Simulated beta crash verification'),
      StackTrace.current,
      reason: 'Verifikasi hook Crashlytics untuk error fatal',
      fatal: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final records = widget.monitoringService.records;
    final isFirebase = widget.monitoringService.isFirebaseConnected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Beta Release & Monitoring'),
        actions: [
          IconButton(
            key: const Key('clear_logs_button'),
            tooltip: 'Bersihkan Log Lokal',
            icon: const Icon(Icons.delete_sweep),
            onPressed: widget.monitoringService.clearRecords,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kandidat Beta: campus_notify',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text('Versi / Build: 1.1.0-beta.1+2'),
                  const Text(
                    'Target Distribusi: Internal Testing / Firebase App Distribution',
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    avatar: Icon(
                      isFirebase ? Icons.cloud_done : Icons.developer_mode,
                      size: 18,
                    ),
                    label: Text(
                      isFirebase
                          ? 'Firebase Crashlytics & Analytics Aktif'
                          : 'Mode Demonstrasi Lokal (Tanpa Kredensial Firebase)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                key: const Key('trigger_analytics_button'),
                onPressed: _emitAnalyticsEvent,
                icon: const Icon(Icons.analytics_outlined),
                label: const Text('Kirim Event Analytics Non-Sensitif'),
              ),
              OutlinedButton.icon(
                key: const Key('trigger_non_fatal_button'),
                onPressed: _emitSanitizedNonFatalError,
                icon: const Icon(Icons.shield_outlined),
                label: const Text('Uji Error Non-Fatal + Redaksi PII'),
              ),
              OutlinedButton.icon(
                key: const Key('trigger_fatal_button'),
                onPressed: _emitSimulatedFatalCrash,
                icon: const Icon(Icons.bug_report_outlined),
                label: const Text('Simulasi Crash Fatal Crashlytics'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Telemetry Inspector (Log Tersanitasi)',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (records.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Belum ada event atau laporan error yang dicatat pada sesi ini.',
                  key: Key('empty_telemetry_text'),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ...records.map(
              (record) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(_iconForType(record.type)),
                  title: Text(record.name),
                  subtitle: Text(record.details.toString()),
                ),
              ),
            ),
        ],
      ),
    );
  }

  IconData _iconForType(TelemetryType type) {
    switch (type) {
      case TelemetryType.analyticsEvent:
        return Icons.bar_chart;
      case TelemetryType.crashError:
        return Icons.warning_amber_rounded;
      case TelemetryType.breadcrumb:
        return Icons.info_outline;
    }
  }
}

