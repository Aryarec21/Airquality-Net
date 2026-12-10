import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'xgb_model.dart';

/// "Sistem cerdas" di dalam aplikasi. Alurnya sama dengan skrip Python teman:
///  1. Ambil data dari `sensor_data`, per lokasi (titik).
///  2. Regresi Ridge (alpha 10) per sensor: fitur [step, sin(jam), cos(jam)] -> estimasi
///     suhu, kelembapan, MQ135, GP2Y, tegangan GP2Y untuk hari target.
///  3. Estimasi itu + kode lokasi + jam/menit dimasukkan ke model XGBoost (polusi & cuaca)
///     yang diekspor dari Python (assets/model/model_sc.json).
///  4. Hasil ditulis ke `hasil_prediksi_harian` dan `riwayat_prediksi` dengan field yang sama.
///
/// Rentang H+1..H+3 dari hari ini (WITA). Tanggal yang sudah punya prediksi TIDAK dihitung ulang,
/// hanya tanggal yang kosong yang dihitung.
class PredictionEngine {
  PredictionEngine({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  static const _asset = 'assets/model/model_sc.json';

  /// true = suhu, kelembapan, dan kondisi cuaca per hari diambil dari prakiraan cuaca nyata
  /// (Open-Meteo, lokasi Parepare). Prediksi polusi TETAP dari model XGBoost.
  /// Ubah ke false untuk kembali memakai cuaca dari model sensor.
  static const _pakaiCuacaNyata = true;
  static const _lat = -4.0135;
  static const _lon = 119.6255;
  static const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

  Map<String, dynamic>? _paket;
  XgbModel? _polusi;
  XgbModel? _cuaca;

  static String _norm(String s) {
    final t = s.trim().toLowerCase();
    final m = RegExp(r'^titik[\s_-]*(\d+)$').firstMatch(t);
    if (m != null) return 'titik_${m.group(1)}';
    return t.replaceAll(RegExp(r'\s+'), '_');
  }

  static String _two(int v) => v.toString().padLeft(2, '0');
  static String _key(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
  static String _hms(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}:${_two(d.second)}';

  /// tanggal(yyyy-MM-dd) -> {suhu, kel, label}. Kosong kalau gagal (offline, dll).
  Future<Map<String, Map<String, dynamic>>> _cuacaNyata() async {
    if (!_pakaiCuacaNyata) return {};
    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '$_lat',
        'longitude': '$_lon',
        'daily': 'temperature_2m_max,temperature_2m_min,relative_humidity_2m_mean,weather_code,precipitation_probability_max',
        'timezone': 'Asia/Makassar',
        'forecast_days': '5',
      });
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 8));
      final res = await req.close().timeout(const Duration(seconds: 8));
      final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 8));
      client.close();
      if (res.statusCode != 200) return {};
      final daily = (jsonDecode(body) as Map<String, dynamic>)['daily'] as Map<String, dynamic>;
      final waktu = (daily['time'] as List).cast<String>();
      final out = <String, Map<String, dynamic>>{};
      for (var i = 0; i < waktu.length; i++) {
        final tmax = (daily['temperature_2m_max'][i] as num).toDouble();
        final tmin = (daily['temperature_2m_min'][i] as num).toDouble();
        final hum = (daily['relative_humidity_2m_mean'][i] as num).toDouble();
        final kode = (daily['weather_code'][i] as num).toInt();
        final hujan = (daily['precipitation_probability_max'][i] as num?)?.toDouble() ?? 0;
        // Pemetaan ke tiga label yang dipakai aplikasi
        String label;
        if (kode == 3 || kode == 45 || kode == 48 || kode >= 51 || hujan >= 60) {
          label = 'Mendung / Lembap Tinggi';
        } else if (kode <= 1 && tmax >= 32.0) {
          label = 'Cerah Terik';
        } else {
          label = 'Cerah Berawan';
        }
        out[waktu[i]] = {'suhu': (tmax + tmin) / 2, 'kel': hum, 'label': label};
      }
      return out;
    } catch (_) {
      return {};
    }
  }

  Future<void> _muatModel() async {
    if (_paket != null) return;
    final teks = await rootBundle.loadString(_asset);
    _paket = jsonDecode(teks) as Map<String, dynamic>;
    _polusi = XgbModel.fromJson(_paket!['polusi'] as Map<String, dynamic>);
    _cuaca = XgbModel.fromJson(_paket!['cuaca'] as Map<String, dynamic>);
  }

  Future<String> run({int limit = 8000}) async {
    await _muatModel();
    final paket = _paket!;
    final kodeLokasi = (paket['lokasi'] as Map).map((k, v) => MapEntry(k as String, (v as num).toInt()));

    final nowWita = DateTime.now().toUtc().add(const Duration(hours: 8));
    final today = DateTime.utc(nowWita.year, nowWita.month, nowWita.day);
    final targets = [for (var n = 1; n <= 3; n++) today.add(Duration(days: n))];

    // Prediksi yang sudah ada: lokasi -> tanggal -> dokumen (yang terbaru menang)
    final ada = <String, Map<String, Map<String, dynamic>>>{};
    final existSnap = await _db.collection('hasil_prediksi_harian').get();
    int ms(Map<String, dynamic>? m) => (m?['waktu_dibuat'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
    for (final doc in existSnap.docs) {
      final d = doc.data();
      final tgl = d['tanggal_prediksi'];
      if (tgl is! String || tgl.length < 10) continue;
      final lok = _norm((d['node_id'] as String?) ?? doc.id.replaceFirst(RegExp(r'_hari_\d+$'), ''));
      final map = ada.putIfAbsent(lok, () => {});
      final lama = map[tgl.substring(0, 10)];
      if (lama == null || ms(d) >= ms(lama)) map[tgl.substring(0, 10)] = d;
    }

    // Ada tanggal yang kosong? Kalau tidak, tidak perlu membaca data sensor sama sekali.
    final perluHitung = kodeLokasi.keys.any((lok) => targets.any((t) => ada[lok]?[_key(t)] == null));
    final adaDataLama = ada.isNotEmpty;
    if (!perluHitung && adaDataLama) {
      return 'Prediksi sudah lengkap untuk ${_key(targets.first)} s/d ${_key(targets.last)}. Tidak ada yang perlu dihitung.';
    }

    // Ambil data sensor
    final snap = await _db
        .collection('sensor_data')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();
    final perLokasi = <String, List<_S>>{};
    var dipakai = 0;
    for (final doc in snap.docs) {
      final d = doc.data();
      final ts = d['timestamp'];
      if (ts is! Timestamp) continue;
      final gp = d['gp2y_raw'], mq = d['mq135_raw'], su = d['suhu'], kl = d['kelembaban'];
      if (gp is! num || mq is! num || su is! num || kl is! num) continue;
      final volt = d['gp2y_volt'] is num ? (d['gp2y_volt'] as num).toDouble() : double.nan;
      final lok = _norm((d['lokasi'] as String?) ?? (d['node_id'] as String?) ?? 'lokasi_default');
      perLokasi.putIfAbsent(lok, () => []).add(_S(
        ts.toDate().toUtc().add(const Duration(hours: 8)),
        su.toDouble(), kl.toDouble(), mq.toDouble(), gp.toDouble(), volt,
      ));
      dipakai++;
    }
    if (dipakai == 0) return 'Belum ada data sensor di Firestore, jadi belum ada yang bisa diprediksi.';

    final cuacaNyata = await _cuacaNyata();
    final batch = _db.batch();
    var titik = 0, baru = 0, dipakaiUlang = 0, tidakDikenal = 0;

    for (final e in perLokasi.entries) {
      final lokasi = e.key;
      final kode = kodeLokasi[lokasi];
      if (kode == null) {
        tidakDikenal++;
        continue; // lokasi ini belum ada saat model dilatih
      }
      final data = e.value..sort((a, b) => a.t.compareTo(b.t)); // urut waktu naik
      final n = data.length;
      final last = data.last.t;

      // Median untuk mengisi tegangan yang kosong (sama seperti skrip: fillna median)
      final voltAda = data.map((s) => s.volt).where((v) => !v.isNaN).toList()..sort();
      final voltMed = voltAda.isEmpty ? 0.0 : voltAda[voltAda.length ~/ 2];
      final yVolt = [for (final s in data) s.volt.isNaN ? voltMed : s.volt];

      // Fitur tren: [step, sin(jam), cos(jam)]
      final X = <List<double>>[
        for (var i = 0; i < n; i++)
          [
            i.toDouble(),
            sin(2 * pi * data[i].t.hour / 24.0),
            cos(2 * pi * data[i].t.hour / 24.0),
          ]
      ];
      final reg = {
        'suhu': _ridge(X, [for (final s in data) s.suhu], 10.0),
        'kel': _ridge(X, [for (final s in data) s.kel], 10.0),
        'mq': _ridge(X, [for (final s in data) s.mq], 10.0),
        'gp': _ridge(X, [for (final s in data) s.gp], 10.0),
        'volt': _ridge(X, yVolt, 10.0),
      };

      // Jumlah baris per 24 jam dari interval rata-rata data
      var stepPerHari = 1440;
      if (n > 1) {
        final durasi = data.last.t.difference(data.first.t).inMilliseconds / 1000.0;
        final interval = max(1.0, durasi / (n - 1));
        stepPerHari = (86400.0 / interval).round();
      }

      for (var k = 1; k <= 3; k++) {
        final target = targets[k - 1];
        final lama = ada[lokasi]?[_key(target)];
        final nama = _hari[target.weekday - 1];

        // Sudah pernah diprediksi: tidak dihitung ulang, cukup dipindah ke slot hari_ke baru.
        if (lama != null) {
          batch.set(_db.collection('hasil_prediksi_harian').doc('${lokasi}_hari_$k'), {
            ...lama,
            'hari_ke': k,
            'nama_hari': nama,
            'waktu_dibuat': FieldValue.serverTimestamp(),
          });
          dipakaiUlang++;
          continue;
        }

        // Waktu prediksi = tanggal target dengan jam:menit dari data terakhir (seperti skrip)
        final tsPred = DateTime.utc(target.year, target.month, target.day, last.hour, last.minute, last.second);
        final selisihHari = max(1, target.difference(DateTime.utc(last.year, last.month, last.day)).inDays);
        final stepDepan = n + selisihHari * stepPerHari;
        final xd = [
          stepDepan.toDouble(),
          sin(2 * pi * tsPred.hour / 24.0),
          cos(2 * pi * tsPred.hour / 24.0),
        ];

        final suhu = _pakai(reg['suhu']!, xd).clamp(20.0, 42.0).toDouble();
        final kel = _pakai(reg['kel']!, xd).clamp(30.0, 100.0).toDouble();
        final mq = _pakai(reg['mq']!, xd).round().clamp(100, 4095).toInt();
        final gp = _pakai(reg['gp']!, xd).round().clamp(1, 4095).toInt();
        final volt = _pakai(reg['volt']!, xd).clamp(0.1, 3.3).toDouble();

        final fitur = <double>[
          kode.toDouble(), suhu, kel, mq.toDouble(), gp.toDouble(), volt,
          tsPred.hour.toDouble(), tsPred.minute.toDouble(),
        ];
        final hasilPolusi = _polusi!.predict(fitur);
        final hasilCuaca = _cuaca!.predict(fitur);

        final nyata = cuacaNyata[_key(target)];
        final payload = <String, dynamic>{
          'node_id': lokasi,
          'hari_ke': k,
          'nama_hari': nama,
          'tanggal_prediksi': '${_key(tsPred)} ${_hms(tsPred)}',
          'timestamp_prediksi': Timestamp.fromDate(tsPred.subtract(const Duration(hours: 8))),
          'prediksi_polusi': hasilPolusi,
          'prediksi_cuaca': nyata != null ? nyata['label'] as String : hasilCuaca,
          'estimasi_gp2y_raw': gp,
          'estimasi_gp2y_volt': double.parse(volt.toStringAsFixed(3)),
          'estimasi_mq135_raw': mq,
          'estimasi_suhu': double.parse(((nyata?['suhu'] as double?) ?? suhu).toStringAsFixed(2)),
          'estimasi_kelembaban': double.parse(((nyata?['kel'] as double?) ?? kel).toStringAsFixed(2)),
          if (nyata != null) 'sumber_cuaca': 'Open-Meteo (prakiraan cuaca Parepare)',
          'akurasi_model_polusi': _polusi!.akurasi,
          'akurasi_model_cuaca': _cuaca!.akurasi,
          'total_data_latih': (paket['total_data_latih'] as num).toInt(),
          'sumber': 'aplikasi (XGBoost + Ridge dari skrip)',
          'waktu_dibuat': FieldValue.serverTimestamp(),
        };
        batch.set(_db.collection('hasil_prediksi_harian').doc('${lokasi}_hari_$k'), payload);
        batch.set(_db.collection('riwayat_prediksi').doc(), payload);
        baru++;
      }
      titik++;
    }

    if (baru + dipakaiUlang > 0) await batch.commit();
    final catatan = tidakDikenal > 0
        ? ' ($tidakDikenal lokasi belum ada di model, ekspor ulang model untuk memasukkannya)'
        : '';
    return 'Prediksi diperbarui untuk $titik titik ($baru hari baru dihitung, '
        '$dipakaiUlang hari dipakai ulang) dari $dipakai bacaan sensor.$catatan';
  }

  // ---- Ridge (sama dengan sklearn.linear_model.Ridge, alpha, fit_intercept=True) ----
  /// Mengembalikan [w0, w1, w2, intercept].
  static List<double> _ridge(List<List<double>> X, List<double> y, double alpha) {
    final n = X.length;
    final p = X.first.length;
    final mx = List<double>.filled(p, 0);
    var my = 0.0;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < p; j++) {
        mx[j] += X[i][j];
      }
      my += y[i];
    }
    for (var j = 0; j < p; j++) {
      mx[j] /= n;
    }
    my /= n;

    final a = List.generate(p, (_) => List<double>.filled(p + 1, 0)); // [A | b]
    for (var i = 0; i < n; i++) {
      final yc = y[i] - my;
      for (var r = 0; r < p; r++) {
        final xr = X[i][r] - mx[r];
        for (var c = 0; c < p; c++) {
          a[r][c] += xr * (X[i][c] - mx[c]);
        }
        a[r][p] += xr * yc;
      }
    }
    for (var r = 0; r < p; r++) {
      a[r][r] += alpha;
    }
    // eliminasi Gauss dengan pivot
    for (var col = 0; col < p; col++) {
      var piv = col;
      for (var r = col + 1; r < p; r++) {
        if (a[r][col].abs() > a[piv][col].abs()) piv = r;
      }
      final tmp = a[col];
      a[col] = a[piv];
      a[piv] = tmp;
      final d = a[col][col];
      if (d.abs() < 1e-12) continue;
      for (var c = col; c <= p; c++) {
        a[col][c] /= d;
      }
      for (var r = 0; r < p; r++) {
        if (r == col) continue;
        final f = a[r][col];
        if (f == 0) continue;
        for (var c = col; c <= p; c++) {
          a[r][c] -= f * a[col][c];
        }
      }
    }
    final w = [for (var j = 0; j < p; j++) a[j][p]];
    var inter = my;
    for (var j = 0; j < p; j++) {
      inter -= mx[j] * w[j];
    }
    return [...w, inter];
  }

  static double _pakai(List<double> m, List<double> x) {
    var s = m.last;
    for (var j = 0; j < x.length; j++) {
      s += m[j] * x[j];
    }
    return s;
  }
}

class _S {
  _S(this.t, this.suhu, this.kel, this.mq, this.gp, this.volt);
  final DateTime t;
  final double suhu, kel, mq, gp, volt;
}
