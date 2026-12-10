import 'package:cloud_firestore/cloud_firestore.dart';
import 'models/forecast_day.dart';
import 'models/weather_day.dart';

/// Hasil prediksi 3 hari untuk satu titik, sudah diubah ke model aplikasi
class PredictionData {
  final List<ForecastDay> forecast;
  final List<WeatherDay> weather;
  final double? akurasiPolusi;
  final DateTime? waktuPrediksi;

  const PredictionData({
    required this.forecast,
    required this.weather,
    this.akurasiPolusi,
    this.waktuPrediksi,
  });
}

/// Membaca koleksi hasil_prediksi_harian.
/// Skrip XGBoost menulis satu dokumen per titik per hari dengan id
/// '<lokasi>_hari_<n>' (mis. titik_3_hari_1, titik_3_hari_2, titik_3_hari_3).
/// Dokumen dikelompokkan berdasarkan field node_id (= lokasi, mis. 'titik_3'),
/// lalu diurutkan berdasarkan hari_ke.
class PredictionRepository {
  PredictionRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const _collection = 'hasil_prediksi_harian';

  /// Stream realtime: kunci = node_id (mis. 'titik_3').
  Stream<Map<String, PredictionData>> watchAll() {
    return _db.collection(_collection).snapshots().map((snap) {
      final grup = <String, List<Map<String, dynamic>>>{};
      for (final doc in snap.docs) {
        final d = doc.data();
        // Kalau node_id tidak ada, ambil dari id dokumen: '<lokasi>_hari_<n>'
        final mentah = (d['node_id'] as String?) ??
            doc.id.replaceFirst(RegExp(r'_hari_\d+$'), '');
        grup.putIfAbsent(_normalisasi(mentah), () => []).add(d);
      }

      final out = <String, PredictionData>{};
      grup.forEach((lokasi, items) {
        final parsed = _parse(items);
        if (parsed != null) out[lokasi] = parsed;
      });
      return out;
    });
  }

  /// Menyamakan penulisan lokasi: 'titik 1', 'Titik_1', 'titik1' -> 'titik_1'.
  /// Nama lain (mis. 'kampus') hanya dirapikan: huruf kecil, spasi jadi '_'.
  static String _normalisasi(String s) {
    final t = s.trim().toLowerCase();
    final m = RegExp(r'^titik[\s_-]*(\d+)$').firstMatch(t);
    if (m != null) return 'titik_${m.group(1)}';
    return t.replaceAll(RegExp(r'\s+'), '_');
  }

  PredictionData? _parse(List<Map<String, dynamic>> items) {
    // Satu tanggal hanya boleh muncul sekali. Kalau ada dokumen ganda untuk tanggal yang sama
    // (mis. sisa skrip Python dan hasil aplikasi), pakai yang waktu_dibuat-nya paling baru.
    // Lalu tampilkan 3 tanggal terbaru, urut dari yang paling awal.
    int ms(Map<String, dynamic> m) => (m['waktu_dibuat'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
    final perTanggal = <String, Map<String, dynamic>>{};
    for (final it in items) {
      final tgl = it['tanggal_prediksi'];
      if (tgl is! String || tgl.length < 10) continue;
      final k = tgl.substring(0, 10);
      final lama = perTanggal[k];
      if (lama == null || ms(it) >= ms(lama)) perTanggal[k] = it;
    }
    final kunci = perTanggal.keys.toList()..sort();
    final terakhir = kunci.length > 3 ? kunci.sublist(kunci.length - 3) : kunci;
    items = [for (final k in terakhir) perTanggal[k]!];
    if (items.isEmpty) return null;

    try {
      final first = items.first;
      return PredictionData(
        forecast: items.map(ForecastDay.fromMap).toList(),
        weather: items.map(WeatherDay.fromMap).toList(),
        akurasiPolusi: (first['akurasi_model_polusi'] as num?)?.toDouble(),
        waktuPrediksi: (first['waktu_dibuat'] as Timestamp?)?.toDate(),
      );
    } catch (_) {
      // Dokumen dengan field tidak lengkap diabaikan, bukan membuat aplikasi error
      return null;
    }
  }
}
