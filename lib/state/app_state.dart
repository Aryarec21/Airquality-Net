import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../core/utils/aqi_level.dart';
import '../data/models/forecast_day.dart';
import '../data/models/weather_day.dart';
import '../data/prediction_repository.dart';
import '../data/sensor_points.dart';

/// Ringkasan satu hari: berapa titik yang diprediksi Aman / Sedang / Bahaya.
class DaySummary {
  final int baik;
  final int sedang;
  final int berbahaya;
  const DaySummary(this.baik, this.sedang, this.berbahaya);

  int get total => baik + sedang + berbahaya;

  /// Kategori terbanyak. Kalau seri, ambil yang lebih berbahaya (lebih aman).
  AqiLevel get level {
    if (berbahaya >= sedang && berbahaya >= baik) return AqiLevel.berbahaya;
    if (sedang >= baik) return AqiLevel.sedang;
    return AqiLevel.baik;
  }

  /// Teks seperti keluaran model, supaya ForecastDay.level ikut kategori terbanyak
  String get modelLabel => switch (level) {
        AqiLevel.baik => 'Aman (Hijau)',
        AqiLevel.sedang => 'Sedang (Kuning)',
        AqiLevel.berbahaya => 'Bahaya (Merah)',
      };
}

/// State bersama untuk semua layar. Data prediksi datang dari Firestore,
/// satu dokumen per titik sensor.
class AppState extends ChangeNotifier {
  AppState(this._repo) {
    _listen();
  }

  final PredictionRepository _repo;
  StreamSubscription<Map<String, PredictionData>>? _sub;

  Map<String, PredictionData> _points = const {};

  // Rata-rata seluruh titik: dipakai Beranda, Tren, dan Detail Blok
  List<ForecastDay> _forecast = const [];
  List<WeatherDay> _weather = const [];
  List<DaySummary> _summaries = const [];

  bool _loading = true;
  String? _error;

  int _selectedDay = 0;
  int _selectedPoint = 0; // indeks titik terpilih di Peta/Detail

  // ---- data prediksi (rata-rata blok) ----
  List<ForecastDay> get forecast => _forecast;
  List<WeatherDay> get weather => _weather;
  bool get hasData => _forecast.isNotEmpty;

  /// Ringkasan sebaran Aman/Sedang/Bahaya untuk hari ke-i
  DaySummary summary(int i) => _summaries[i.clamp(0, _summaries.length - 1)];
  DaySummary get daySummary => summary(selectedDay);
  bool get loading => _loading;
  String? get error => _error;

  // ---- data per titik ----
  ForecastDay? pointForecast(String id, int day) {
    final d = _points[id];
    if (d == null || day < 0 || day >= d.forecast.length) return null;
    return d.forecast[day];
  }

  WeatherDay? pointWeather(String id, int day) {
    final d = _points[id];
    if (d == null || day < 0 || day >= d.weather.length) return null;
    return d.weather[day];
  }

  // ---- pilihan pengguna ----
  int get selectedDay => hasData ? min(_selectedDay, _forecast.length - 1) : 0;
  int get selectedPoint => _selectedPoint;
  SensorPoint get point => sensorPoints[_selectedPoint];
  // Saat data belum ada, layar tidak boleh error: pakai nilai kosong.
  // Layar yang menampilkannya harus mengecek hasData dulu.
  static const _emptyDay =
      ForecastDay(shortName: '-', date: 0, longLabel: 'Belum ada data', gp2yRaw: 0);
  static const _emptyWeather = WeatherDay(tempC: 0, humidity: 0);

  ForecastDay get day => hasData ? _forecast[selectedDay] : _emptyDay;
  WeatherDay get todayWeather => hasData ? _weather[selectedDay] : _emptyWeather;

  void selectDay(int i) {
    _selectedDay = hasData ? i.clamp(0, _forecast.length - 1) : 0;
    notifyListeners();
  }

  void selectPoint(int i) {
    _selectedPoint = i.clamp(0, sensorPoints.length - 1);
    notifyListeners();
  }

  // ---- koneksi Firestore ----
  void _listen() {
    _sub?.cancel();
    _loading = true;
    _error = null;
    notifyListeners();

    _sub = _repo.watchAll().listen(
      (data) {
        _loading = false;
        _points = data;
        _recompute();
        _error = hasData
            ? null
            : 'Belum ada hasil prediksi di server. Jalankan skrip prediksi terlebih dahulu.';
        notifyListeners();
      },
      onError: (Object e) {
        _loading = false;
        if (!hasData) _error = 'Tidak dapat mengambil data dari server.\n$e';
        notifyListeners();
      },
    );
  }

  /// Ringkasan blok (Beranda, Tren). Sumber suara:
  ///  - titik_1..titik_7 yang datanya ada; kalau tidak ada satu pun,
  ///  - semua lokasi lain di hasil_prediksi_harian (1 suara per lokasi).
  /// Kategori hari = kategori terbanyak di antara lokasi (seri: yang lebih berbahaya).
  void _recompute() {
    final titik = sensorPointIds.where(_points.containsKey).map((id) => _points[id]!).toList();
    final voters = titik.isNotEmpty ? titik : _points.values.toList();

    void kosong() {
      _forecast = const [];
      _weather = const [];
      _summaries = const [];
    }

    if (voters.isEmpty) return kosong();
    final n = voters.map((d) => min(d.forecast.length, d.weather.length)).reduce(min);
    if (n == 0) return kosong();

    int avg(Iterable<int> v) => (v.reduce((a, b) => a + b) / v.length).round();

    final sums = <DaySummary>[];
    final fc = <ForecastDay>[];
    final wx = <WeatherDay>[];

    for (var i = 0; i < n; i++) {
      var baik = 0, sedang = 0, bahaya = 0;
      final cuaca = <String, int>{};
      for (final d in voters) {
        switch (d.forecast[i].level) {
          case AqiLevel.baik:
            baik++;
          case AqiLevel.sedang:
            sedang++;
          case AqiLevel.berbahaya:
            bahaya++;
        }
        final kondisi = d.weather[i].condition;
        cuaca[kondisi] = (cuaca[kondisi] ?? 0) + 1;
      }

      final sum = DaySummary(baik, sedang, bahaya);
      sums.add(sum);

      final base = voters.first.forecast[i];
      fc.add(ForecastDay(
        shortName: base.shortName,
        date: base.date,
        longLabel: base.longLabel,
        gp2yRaw: avg(voters.map((d) => d.forecast[i].gp2yRaw)),
        mq135: avg(voters.map((d) => d.forecast[i].mq135)),
        kategoriModel: sum.modelLabel,
      ));

      final teratas = cuaca.entries.reduce((x, y) => y.value > x.value ? y : x);
      wx.add(WeatherDay(
        tempC: avg(voters.map((d) => d.weather[i].tempC)),
        humidity: avg(voters.map((d) => d.weather[i].humidity)),
        kondisiModel: teratas.key,
      ));
    }

    _summaries = sums;
    _forecast = fc;
    _weather = wx;
  }

  void retry() => _listen();

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
