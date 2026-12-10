import '../../core/utils/aqi_level.dart';

const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Satu hari prediksi. Bentuknya mengikuti dokumen Firestore dari model XGBoost.
class ForecastDay {
  final String shortName; // Kam
  final int date; // 15
  final String longLabel; // Kamis, 15 Okt (hari ini)
  final int gp2yRaw; // estimasi_gp2y_raw (debu)
  final int mq135; // estimasi_mq135_raw (gas)
  final String? kategoriModel; // prediksi_polusi dari model

  const ForecastDay({
    required this.shortName,
    required this.date,
    required this.longLabel,
    required this.gp2yRaw,
    this.mq135 = 0,
    this.kategoriModel,
  });

  /// Nilai yang ditampilkan = nilai debu GP2Y dari model (tanpa konversi)
  int get aqi => gp2yRaw;

  /// Kategori: pakai hasil model kalau ada, kalau tidak hitung dari indeks
  AqiLevel get level => kategoriModel != null
      ? AqiLevel.fromModel(kategoriModel!)
      : AqiLevel.fromAqi(aqi);

  /// Dipakai nanti saat membaca Firestore (satu elemen 'prediksi_3_hari')
  factory ForecastDay.fromMap(Map<String, dynamic> m) {
    final dt = DateTime.parse((m['tanggal_prediksi'] as String).replaceFirst(' ', 'T'));
    final nama = m['nama_hari'] as String;
    return ForecastDay(
      shortName: nama.substring(0, 3),
      date: dt.day,
      longLabel: '$nama, ${dt.day} ${_bulan[dt.month - 1]}',
      gp2yRaw: (m['estimasi_gp2y_raw'] as num).round(),
      mq135: (m['estimasi_mq135_raw'] as num).round(),
      kategoriModel: m['prediksi_polusi'] as String?,
    );
  }
}
