import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Kategori sama persis dengan model XGBoost, berdasarkan nilai sensor debu GP2Y:
///   Aman   : nilai <= 400
///   Sedang : 401 - 900
///   Bahaya : nilai > 900
/// Aplikasi menampilkan nilai itu apa adanya (tanpa konversi).
enum AqiLevel {
  baik,
  sedang,
  berbahaya;

  static AqiLevel fromAqi(int aqi) {
    if (aqi <= 400) return AqiLevel.baik;
    if (aqi <= 900) return AqiLevel.sedang;
    return AqiLevel.berbahaya;
  }

  /// Dari teks keluaran model, mis. 'Aman (Hijau)', 'Sedang (Kuning)', 'Bahaya (Merah)'
  static AqiLevel fromModel(String label) {
    if (label.startsWith('Aman')) return AqiLevel.baik;
    if (label.startsWith('Sedang')) return AqiLevel.sedang;
    return AqiLevel.berbahaya;
  }

  String get label => switch (this) {
        AqiLevel.baik => 'Aman',
        AqiLevel.sedang => 'Sedang',
        AqiLevel.berbahaya => 'Bahaya',
      };

  /// Warna utama (kartu, tile, bar)
  Color get color => switch (this) {
        AqiLevel.baik => AppColors.green,
        AqiLevel.sedang => AppColors.yellow,
        AqiLevel.berbahaya => AppColors.red,
      };

  /// Warna teks di atas [color]
  Color get onColor =>
      this == AqiLevel.sedang ? AppColors.ink : Colors.white;

  /// Warna latar lembut (badge)
  Color get soft => switch (this) {
        AqiLevel.baik => const Color(0xFFDDF3E4),
        AqiLevel.sedang => const Color(0xFFFFF0C2),
        AqiLevel.berbahaya => const Color(0xFFFBD9D5),
      };

  /// Warna teks untuk badge [soft]
  Color get softText => switch (this) {
        AqiLevel.baik => const Color(0xFF146B3A),
        AqiLevel.sedang => const Color(0xFF7A5600),
        AqiLevel.berbahaya => const Color(0xFFA3231A),
      };

  String get description => switch (this) {
        AqiLevel.baik =>
          'Udara bersih di blok Anda. Aman untuk aktivitas luar ruangan.',
        AqiLevel.sedang =>
          'Kualitas udara dapat diterima, namun kelompok sensitif perlu berhati-hati.',
        AqiLevel.berbahaya =>
          'Polusi diprediksi tinggi di blok Anda. Siapkan langkah antisipasi sejak dini.',
      };

  String get advice => switch (this) {
        AqiLevel.baik =>
          'Nikmati aktivitas di luar ruangan. Tidak perlu masker khusus.',
        AqiLevel.sedang =>
          'Kelompok sensitif (asma, lansia, anak) sebaiknya mengurangi aktivitas berat di luar ruangan.',
        AqiLevel.berbahaya =>
          'Gunakan masker N95 saat keluar, tunda olahraga luar ruangan, dan tutup jendela. Hubungi tenaga kesehatan bila sesak.',
      };
}
