import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/aqi_level.dart';
import '../../core/widgets/day_selector.dart';
import '../../state/app_state.dart';

/// Beranda: keterangan hari + prediksi 3 hari ke depan.
/// Kategori tiap hari = kategori terbanyak di antara titik sensor
/// (Aman / Sedang / Bahaya), dari hasil_prediksi_harian.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.hasData) return _EmptyHome(loading: state.loading);

    final day = state.day;
    final sum = state.daySummary;
    final level = sum.level;
    final cuaca = state.todayWeather.condition;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Header(),
            const SizedBox(height: 16),

            // Kartu utama: hari terpilih + kategori terbanyak
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: level.color,
                borderRadius: BorderRadius.circular(24),
              ),
              child: DefaultTextStyle(
                style: TextStyle(color: level.onColor),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(day.longLabel,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.88),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text('Prediksi AI',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700, color: level.softText)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(level.label,
                        style: const TextStyle(
                            fontSize: 44, fontWeight: FontWeight.w800, height: 1, letterSpacing: -1)),
                    const SizedBox(height: 6),
                    Text(_ringkasTitik(sum),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('Cuaca: $cuaca',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    Text(level.description,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, height: 1.45)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Pilih hari
            DaySelector(
              selected: state.selectedDay,
              onSelected: context.read<AppState>().selectDay,
              showLevelDot: true,
            ),
            const SizedBox(height: 20),

            // Ringkasan tiap hari
            const Text('Prediksi 3 hari ke depan',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (var i = 0; i < state.forecast.length; i++) ...[
              _DayRow(
                label: state.forecast[i].longLabel,
                summary: state.summary(i),
                selected: i == state.selectedDay,
                onTap: () => context.read<AppState>().selectDay(i),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),

            // Saran kesehatan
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
                  const Text('Saran antisipasi kesehatan',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(level.advice,
                      style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.body)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "5 dari 7 titik Aman · 1 Sedang · 1 Bahaya"
  static String _ringkasTitik(DaySummary s) {
    if (s.total <= 1) return 'Berdasarkan 1 lokasi';
    final lvl = s.level;
    final utama = switch (lvl) {
      AqiLevel.baik => s.baik,
      AqiLevel.sedang => s.sedang,
      AqiLevel.berbahaya => s.berbahaya,
    };
    final lain = <String>[
      if (lvl != AqiLevel.baik && s.baik > 0) '${s.baik} Aman',
      if (lvl != AqiLevel.sedang && s.sedang > 0) '${s.sedang} Sedang',
      if (lvl != AqiLevel.berbahaya && s.berbahaya > 0) '${s.berbahaya} Bahaya',
    ];
    final awal = '$utama dari ${s.total} titik ${lvl.label}';
    return lain.isEmpty ? awal : '$awal · ${lain.join(' · ')}';
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Lokasi Anda',
                  style: TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
              SizedBox(height: 2),
              Text('Area Kampus',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        _BellButton(onTap: () => context.push(Routes.riwayat)),
      ],
    );
  }
}

/// Satu baris hari: nama hari, bar sebaran titik, label kategori terbanyak
class _DayRow extends StatelessWidget {
  final String label;
  final DaySummary summary;
  final bool selected;
  final VoidCallback onTap;
  const _DayRow({
    required this.label,
    required this.summary,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final level = summary.level;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.ink : AppColors.border, width: selected ? 2 : 1),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  _Bar(summary: summary),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: level.soft, borderRadius: BorderRadius.circular(12)),
              child: Text(level.label,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: level.softText)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bar kecil: proporsi titik Aman (hijau), Sedang (kuning), Bahaya (merah)
class _Bar extends StatelessWidget {
  final DaySummary summary;
  const _Bar({required this.summary});

  @override
  Widget build(BuildContext context) {
    final parts = <(int, Color)>[
      (summary.baik, AppColors.green),
      (summary.sedang, AppColors.yellow),
      (summary.berbahaya, AppColors.red),
    ].where((p) => p.$1 > 0).toList();

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            for (final p in parts) Expanded(flex: p.$1, child: Container(color: p.$2)),
          ],
        ),
      ),
    );
  }
}

/// Beranda saat data prediksi belum ada di Firestore: kerangka tetap tampil,
/// tanpa warna Aman/Sedang/Bahaya.
class _EmptyHome extends StatelessWidget {
  final bool loading;
  const _EmptyHome({required this.loading});

  static const _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = List.generate(3, (i) => now.add(Duration(days: i)));

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Header(),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.chip,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Prediksi 3 hari',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted)),
                  const SizedBox(height: 14),
                  Text(loading ? 'Memuat...' : 'Belum ada data',
                      style: const TextStyle(
                          fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.muted)),
                  const SizedBox(height: 10),
                  const Text(
                    'Hasil prediksi belum tersedia. Akan muncul setelah prediksi masuk ke server.',
                    style: TextStyle(fontSize: 13, height: 1.45, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                for (var i = 0; i < days.length; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                      child: Container(
                        height: 68,
                        decoration: BoxDecoration(
                          color: AppColors.chip,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border, width: 2),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_hari[days[i].weekday - 1],
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text('${days[i].day}',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 3),
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(color: AppColors.border, shape: BoxShape.circle),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BellButton extends StatelessWidget {
  final VoidCallback onTap;
  const _BellButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Lihat riwayat notifikasi',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(Icons.notifications_none_rounded, size: 22),
              Positioned(
                top: 9,
                right: 11,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: AppColors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
