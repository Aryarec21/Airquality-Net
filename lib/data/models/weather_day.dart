/// Kondisi cuaca dari model XGBoost (klasifikasi suhu dan kelembapan).
/// Aturan label: Mendung jika kelembapan >= 81 dan suhu <= 31.5,
/// Terik jika suhu >= 32.5, selain itu Berawan.
class WeatherDay {
  final int tempC; // estimasi_suhu
  final int humidity; // estimasi_kelembaban
  final String? kondisiModel; // prediksi_cuaca dari model

  const WeatherDay({required this.tempC, required this.humidity, this.kondisiModel});

  String get condition {
    if (kondisiModel != null) return kondisiModel!;
    if (humidity >= 81 && tempC <= 31.5) return 'Mendung / Lembap Tinggi';
    if (tempC >= 32.5) return 'Cerah Terik';
    return 'Cerah Berawan';
  }

  String get insight {
    switch (condition) {
      case 'Mendung / Lembap Tinggi':
        return 'Kelembapan tinggi: pembacaan debu dapat meningkat dan partikel cenderung bertahan di udara.';
      case 'Cerah Terik':
        return 'Udara panas dan kering: debu mudah terangkat, pantau kualitas udara siang hari.';
      default:
        return 'Kondisi cuaca relatif netral terhadap sebaran polutan.';
    }
  }

  /// Dipakai nanti saat membaca Firestore (satu elemen 'prediksi_3_hari')
  factory WeatherDay.fromMap(Map<String, dynamic> m) => WeatherDay(
        tempC: (m['estimasi_suhu'] as num).round(),
        humidity: (m['estimasi_kelembaban'] as num).round(),
        kondisiModel: m['prediksi_cuaca'] as String?,
      );
}
