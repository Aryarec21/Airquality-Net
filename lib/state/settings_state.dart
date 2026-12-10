import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan yang disimpan permanen di HP.
class SettingsState extends ChangeNotifier {
  SettingsState._(this._p);
  final SharedPreferences _p;

  static Future<SettingsState> load() async => SettingsState._(await SharedPreferences.getInstance());

  /// Notifikasi berkala (di bilah notifikasi HP)
  bool get notifOn => _p.getBool('notif_on') ?? false;

  /// true = hanya kirim bila kategori Sedang/Bahaya
  bool get onlyAlerts => _p.getBool('only_alerts') ?? false;

  /// Jarak antar notifikasi dalam jam (1-4). Bawaan 2 jam.
  int get intervalHours => _p.getInt('interval_h') ?? 2;

  int get lastEngineMs => _p.getInt('engine_ms') ?? 0;
  String get lastEngineMsg => _p.getString('engine_msg') ?? 'Belum pernah dihitung.';

  /// Onboarding + izin sudah pernah dilewati (atau notifikasi sudah aktif): jangan tampilkan lagi.
  bool get onboardingDone => (_p.getBool('onboarding_done') ?? false) || notifOn;

  Future<void> setOnboardingDone() => _set(() => _p.setBool('onboarding_done', true));
  Future<void> setEngineResult(String msg) => _set(() async {
        await _p.setInt('engine_ms', DateTime.now().millisecondsSinceEpoch);
        await _p.setString('engine_msg', msg);
      });
  Future<void> setNotifOn(bool v) => _set(() => _p.setBool('notif_on', v));
  Future<void> setOnlyAlerts(bool v) => _set(() => _p.setBool('only_alerts', v));
  Future<void> setInterval(int h) => _set(() => _p.setInt('interval_h', h.clamp(1, 4)));
  Future<void> _set(Future<void> Function() f) async {
    await f();
    notifyListeners();
  }
}
