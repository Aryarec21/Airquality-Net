import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/prediction_engine.dart';
import '../state/app_state.dart';
import '../state/settings_state.dart';
import 'notification_service.dart';

/// Dipasang di atas MaterialApp. Tugasnya:
///  - menjalankan sistem cerdas saat aplikasi dibuka (maks. sekali per jam),
///  - menjadwalkan ulang notifikasi bila data prediksi / pengaturan berubah.
class AppBoot extends StatefulWidget {
  final Widget child;
  const AppBoot({super.key, required this.child});

  @override
  State<AppBoot> createState() => _AppBootState();
}

class _AppBootState extends State<AppBoot> with WidgetsBindingObserver {
  late final AppState _app;
  late final SettingsState _set;
  Timer? _debounce;
  String _lastSig = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _app = context.read<AppState>();
    _set = context.read<SettingsState>();
    _app.addListener(_onChange);
    _set.addListener(_onChange);
    _maybePredict();
    _onChange();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      _lastSig = ''; // paksa jadwal diperbarui saat aplikasi dibuka lagi
      _maybePredict();
      _onChange();
    }
  }

  Future<void> _maybePredict() async {
    // Otomatis tanpa tombol: jalan saat aplikasi dibuka / kembali dibuka,
    // dan langsung saat ganti hari. Selain itu minimal berjarak 10 menit.
    final last = DateTime.fromMillisecondsSinceEpoch(_set.lastEngineMs);
    final now = DateTime.now();
    final hariBaru = last.year != now.year || last.month != now.month || last.day != now.day;
    final umur = now.millisecondsSinceEpoch - _set.lastEngineMs;
    if (!hariBaru && umur < const Duration(minutes: 10).inMilliseconds) return;
    try {
      final msg = await context.read<PredictionEngine>().run();
      await _set.setEngineResult(msg);
    } catch (e) {
      // Senyap: kalau gagal (mis. tidak ada internet), coba lagi saat aplikasi dibuka berikutnya.
      debugPrint('Prediksi otomatis gagal: $e');
    }
  }

  String _signature() {
    final days = _app.hasData
        ? List.generate(_app.forecast.length, (i) {
            final s = _app.summary(i);
            return '${s.baik}.${s.sedang}.${s.berbahaya}.${_app.forecast[i].longLabel}';
          }).join('|')
        : 'kosong';
    final d = DateTime.now();
    return '$days#${_set.notifOn}${_set.onlyAlerts}${_set.intervalHours}#${d.year}${d.month}${d.day}';
  }

  void _onChange() {
    final sig = _signature();
    if (sig == _lastSig) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), () {
      _lastSig = _signature();
      NotificationService.instance.reschedule(_app, _set);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _app.removeListener(_onChange);
    _set.removeListener(_onChange);
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
