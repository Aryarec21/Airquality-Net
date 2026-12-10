import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/aqi_level.dart';
import '../../state/app_state.dart';
import 'weather_section.dart';

const _tips = {
  AqiLevel.baik: 'Aman beraktivitas di luar ruangan',
  AqiLevel.sedang: 'Kelompok sensitif waspada',
  AqiLevel.berbahaya: 'Gunakan masker, tunda olahraga luar',
};

class TrendScreen extends StatelessWidget {
  const TrendScreen({super.key});

  static const double _chartHeight = 220;
  static const double _maxBar = 190; // tinggi bar untuk nilai 1500
  static const double _scale = _maxBar / 1500;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final forecast = state.forecast;
    final sel = state.day;
    final level = sel.level;
    String tgl(int i) => forecast[i].longLabel.split(', ').last;
    final rentang = forecast.isEmpty
        ? 'Belum ada data'
        : (forecast.length == 1 ? tgl(0) : '${tgl(0)} – ${tgl(forecast.length - 1)}');
    final risky = forecast.where((d) => d.level == AqiLevel.berbahaya).toList();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('7 titik sensor, 1 blok kampus — proyeksi 3 hari',
                style: TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            const Text('Tren Kualitas Udara',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),

            // Grafik batang nilai debu
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Proyeksi nilai debu harian',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                      Text(rentang,
                          style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: _chartHeight,
                    child: Stack(
                      children: [
                        _refLine(400),
                        _refLine(900),
                        Padding(
                          padding: const EdgeInsets.only(left: 28),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (var i = 0; i < forecast.length; i++)
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(left: i == 0 ? 0 : 16),
                                    child: _Bar(
                                      aqi: forecast[i].aqi,
                                      height: min(forecast[i].aqi, 1500) * _scale,
                                      level: forecast[i].level,
                                      selected: i == state.selectedDay,
                                      label: forecast[i].longLabel,
                                      onTap: () => context.read<AppState>().selectDay(i),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(left: 28),
                    child: Row(
                      children: [
                        for (var i = 0; i < forecast.length; i++)
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(left: i == 0 ? 0 : 16),
                              child: Text(forecast[i].shortName,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.muted)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Kartu hari terpilih
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: level.color,
                borderRadius: BorderRadius.circular(16),
              ),
              child: DefaultTextStyle(
                style: TextStyle(color: level.onColor),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sel.longLabel,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Text('Debu ${sel.aqi} — ${level.label}',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: Text(_tips[level]!,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.35)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Prakiraan cuaca
            const Text('Prakiraan Cuaca',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            const Text('Hujan dan angin ikut memengaruhi polusi',
                style: TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            const WeatherSection(),
            const SizedBox(height: 16),

            // Daftar hari berisiko tinggi
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Waktu berpotensi polusi tinggi',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  if (risky.isEmpty)
                    const Text('Tidak ada hari berisiko tinggi dalam 3 hari ke depan.',
                        style: TextStyle(fontSize: 13, color: AppColors.body)),
                  for (final d in risky)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(d.longLabel,
                              style: const TextStyle(fontSize: 13, color: AppColors.body)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: d.level.soft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('${d.level.label} · ${d.aqi}',
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w800, color: d.level.softText)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Garis batas AQI (400 = Aman/Sedang, 900 = Sedang/Bahaya)
  Widget _refLine(int aqi) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: aqi * _scale,
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text('$aqi',
                style: const TextStyle(
                    fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.muted)),
          ),
          const Expanded(child: Divider(height: 1, color: Color(0xFFB9CBC8))),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final int aqi;
  final double height;
  final AqiLevel level;
  final bool selected;
  final String label;
  final VoidCallback onTap;
  const _Bar({
    required this.aqi,
    required this.height,
    required this.level,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, debu $aqi, ${level.label}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('$aqi', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Container(
              height: height,
              decoration: BoxDecoration(
                color: level.color,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                  bottom: Radius.circular(4),
                ),
                border: selected ? Border.all(color: AppColors.ink, width: 3) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
