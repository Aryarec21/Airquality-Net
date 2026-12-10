import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../core/utils/aqi_level.dart';
import '../state/app_state.dart';
import '../state/settings_state.dart';

/// Satu notifikasi (terjadwal atau sudah lewat) untuk Riwayat.
class NotifEntry {
  final int t; // epoch ms
  final int lvl; // index AqiLevel
  final String title;
  final String body;
  const NotifEntry(this.t, this.lvl, this.title, this.body);

  AqiLevel get level => AqiLevel.values[lvl];
  Map<String, dynamic> toJson() => {'t': t, 'l': lvl, 'ti': title, 'b': body};
  factory NotifEntry.fromJson(Map<String, dynamic> m) =>
      NotifEntry(m['t'] as int, m['l'] as int, m['ti'] as String, m['b'] as String);
}

/// Notifikasi lokal di bilah notifikasi HP.
/// Siklus harian dimulai 06.00 WITA (reset tiap pagi), lalu tiap [intervalHours] jam
/// sampai 24 jam (2 jam => 12 notifikasi per hari). Dijadwalkan 7 hari ke depan
/// dan dijadwalkan ulang setiap aplikasi dibuka atau data prediksi berubah.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  late tz.Location _loc;
  bool _ready = false;

  static const _channelId = 'air_berkala';
  static const _startHour = 6;

  Future<void> init() async {
    tzdata.initializeTimeZones();
    _loc = tz.getLocation('Asia/Makassar');
    tz.setLocalLocation(_loc);
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ));
    _ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Minta izin notifikasi (Android 13+). true = diizinkan.
  Future<bool> requestPermission() async {
    final a = _android;
    if (a == null) return true;
    return await a.requestNotificationsPermission() ?? true;
  }

  Future<bool> hasPermission() async => await _android?.areNotificationsEnabled() ?? true;

  NotificationDetails _details(String body) => NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Peringatan Kualitas Udara',
          channelDescription: 'Ringkasan kualitas udara kampus setiap beberapa jam',
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(body),
          color: const Color(0xFF0E7C86),
        ),
      );

  Future<void> showTest() async {
    const body = 'Notifikasi berfungsi. Peringatan kualitas udara akan muncul di sini.';
    await _plugin.show(9999, 'AirQuality Net', body, _details(body));
  }

  Future<void> reschedule(AppState state, SettingsState s) async {
    if (!_ready) return;
    final prefs = await SharedPreferences.getInstance();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    // 1) jadwal lama yang waktunya sudah lewat -> pindah ke log riwayat
    final log = _readList(prefs.getString('notif_log'));
    final old = _readList(prefs.getString('notif_sched'));
    final seen = log.map((e) => e.t).toSet();
    for (final e in old) {
      if (e.t <= nowMs && !seen.contains(e.t)) log.add(e);
    }
    log.sort((a, b) => b.t.compareTo(a.t));
    await prefs.setString('notif_log', _writeList(log.take(200).toList()));

    // 2) susun jadwal baru (belum dipasang)
    final entries = <NotifEntry>[];
    final aktif = s.notifOn && state.hasData && await hasPermission();
    if (aktif) {
      final now = tz.TZDateTime.now(_loc);
      final interval = s.intervalHours;
      final perHari = 24 ~/ interval;
      final nDays = state.forecast.length;
      for (var off = 0; off < 7; off++) {
        final di = off < nDays ? off : nDays - 1;
        final sum = state.summary(di);
        final lvl = sum.level;
        if (s.onlyAlerts && lvl == AqiLevel.baik) continue;
        final tanggal = state.forecast[di].longLabel;
        final title = 'Udara kampus: ${lvl.label}';
        final body = '$tanggal — ${sum.baik} titik Aman, ${sum.sedang} Sedang, '
            '${sum.berbahaya} Bahaya. ${_saranPendek(lvl)}';
        final base = tz.TZDateTime(_loc, now.year, now.month, now.day + off, _startHour);
        for (var k = 0; k < perHari; k++) {
          final t = base.add(Duration(hours: k * interval));
          if (!t.isAfter(now.add(const Duration(seconds: 20)))) continue;
          entries.add(NotifEntry(t.millisecondsSinceEpoch, lvl.index, title, body));
        }
      }
    }

    // 3) kalau jadwal yang sudah terpasang sama persis, jangan disentuh sama sekali
    final pending = await _plugin.pendingNotificationRequests();
    final lama = old.where((e) => e.t > nowMs).toList();
    if (entries.isNotEmpty &&
        _writeList(entries) == _writeList(lama) &&
        pending.length >= entries.length) {
      return;
    }

    // 4) batalkan HANYA yang masih menunggu. Jangan pakai cancelAll(): itu juga menghapus
    //    notifikasi yang sudah muncul di bilah notifikasi HP.
    for (final p in pending) {
      if (p.id == 9999) continue;
      await _plugin.cancel(p.id);
    }

    // 5) pasang jadwal baru. ID unik per slot waktu (menit sejak 1970) supaya tidak menimpa
    //    notifikasi lama yang masih tampil.
    for (final e in entries) {
      final t = tz.TZDateTime.fromMillisecondsSinceEpoch(_loc, e.t);
      await _plugin.zonedSchedule(
        (e.t ~/ 60000) % 2000000000,
        e.title,
        e.body,
        t,
        _details(e.body),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
    await prefs.setString('notif_sched', _writeList(entries));
  }

  static String _saranPendek(AqiLevel l) => switch (l) {
        AqiLevel.baik => 'Aman beraktivitas di luar ruangan.',
        AqiLevel.sedang => 'Kelompok sensitif sebaiknya berhati-hati.',
        AqiLevel.berbahaya => 'Gunakan masker N95 saat di luar ruangan.',
      };

  /// Untuk diagnosa di Pengaturan: berapa notifikasi yang benar-benar menunggu di HP,
  /// dan kapan yang berikutnya.
  Future<String> statusJadwal() async {
    if (!_ready) return 'Layanan notifikasi belum siap.';
    final izin = await hasPermission();
    if (!izin) return 'Izin notifikasi MATI di pengaturan HP.';
    final pending = await _plugin.pendingNotificationRequests();
    final n = pending.where((p) => p.id != 9999).length;
    if (n == 0) return 'Belum ada notifikasi terjadwal di HP (butuh data prediksi dan saklar menyala).';
    final prefs = await SharedPreferences.getInstance();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final next = _readList(prefs.getString('notif_sched')).where((e) => e.t > nowMs).toList()
      ..sort((a, b) => a.t.compareTo(b.t));
    String two(int v) => v.toString().padLeft(2, '0');
    final jam = next.isEmpty
        ? '-'
        : () {
            final d = DateTime.fromMillisecondsSinceEpoch(next.first.t);
            return '${two(d.day)}/${two(d.month)} ${two(d.hour)}.${two(d.minute)}';
          }();
    return '$n notifikasi terjadwal di HP. Berikutnya: $jam';
  }

  /// Riwayat: notifikasi yang waktunya sudah lewat, terbaru di atas.
  Future<List<NotifEntry>> history() async {
    final prefs = await SharedPreferences.getInstance();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final all = <int, NotifEntry>{};
    for (final e in _readList(prefs.getString('notif_log'))) {
      all[e.t] = e;
    }
    for (final e in _readList(prefs.getString('notif_sched'))) {
      if (e.t <= nowMs) all[e.t] = e;
    }
    final out = all.values.toList()..sort((a, b) => b.t.compareTo(a.t));
    return out.take(200).toList();
  }

  static List<NotifEntry> _readList(String? s) {
    if (s == null || s.isEmpty) return [];
    try {
      return (jsonDecode(s) as List)
          .map((e) => NotifEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static String _writeList(List<NotifEntry> l) => jsonEncode(l.map((e) => e.toJson()).toList());
}
