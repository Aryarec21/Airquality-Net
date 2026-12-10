import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/day_selector.dart';
import '../../state/app_state.dart';

/// Detail satu titik sensor (titik yang dipilih di Peta).
/// Datanya dari Firestore: hasil_prediksi/titik_N. Kalau belum ada, kosong.
class BlockDetailScreen extends StatelessWidget {
  const BlockDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pt = state.point;
    final d = state.selectedDay;
    final f = state.pointForecast(pt.id, d);
    final w = state.pointWeather(pt.id, d);
    final level = f?.level;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.canPop() ? context.pop() : context.go(Routes.peta),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Icon(Icons.arrow_back_rounded, size: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Detail titik · Blok',
                          style: TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
                      Text(pt.name,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Kartu nilai debu
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: level?.color ?? AppColors.chip,
                  borderRadius: BorderRadius.circular(22),
                  border: level == null ? Border.all(color: AppColors.border) : null,
                ),
                child: DefaultTextStyle(
                  style: TextStyle(color: level?.onColor ?? AppColors.muted),
                  child: Row(
                    children: [
                      Text(f == null ? '-' : '${f.gp2yRaw}',
                          style: const TextStyle(
                              fontSize: 52, fontWeight: FontWeight.w800, height: 0.9, letterSpacing: -1)),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(f?.longLabel ?? 'Prediksi 3 hari',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            Text(level?.label ?? 'Belum ada data',
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                            Text(f == null ? pt.id : 'Prediksi AI · ${pt.id}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              if (state.hasData)
                DaySelector(
                  selected: state.selectedDay,
                  onSelected: context.read<AppState>().selectDay,
                  filled: true,
                ),
              if (state.hasData) const SizedBox(height: 14),

              // Rincian
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: f == null
                    ? Text('Belum ada data prediksi untuk ${pt.name} (${pt.id}).',
                        style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.body))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Rincian',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 12),
                          _Bar(name: 'Debu (GP2Y)', value: '${f.gp2yRaw}', unit: 'raw',
                              fraction: f.gp2yRaw / 1500, color: level!.color),
                          const SizedBox(height: 12),
                          _Bar(name: 'Gas (MQ135)', value: '${f.mq135}', unit: 'raw',
                              fraction: f.mq135 / 1000, color: level.color),
                          if (w != null) ...[
                            const SizedBox(height: 12),
                            _Bar(name: 'Suhu', value: '${w.tempC}', unit: '°C',
                                fraction: w.tempC / 50, color: level.color),
                            const SizedBox(height: 12),
                            _Bar(name: 'Kelembapan', value: '${w.humidity}', unit: '%',
                                fraction: w.humidity / 100, color: level.color),
                          ],
                        ],
                      ),
              ),
              if (f != null && w != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Kondisi cuaca',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(w.condition,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(w.insight,
                          style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.body)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Saran antisipasi kesehatan',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(level!.advice,
                          style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.body)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final String name;
  final String value;
  final String unit;
  final double fraction;
  final Color color;
  const _Bar({
    required this.name,
    required this.value,
    required this.unit,
    required this.fraction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(name,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.body)),
            Text.rich(TextSpan(
              text: value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              children: [
                TextSpan(
                  text: ' $unit',
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.muted),
                ),
              ],
            )),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Container(
            height: 8,
            width: double.infinity,
            color: AppColors.chip,
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: fraction.clamp(0.0, 1.0),
              child: Container(color: color),
            ),
          ),
        ),
      ],
    );
  }
}
