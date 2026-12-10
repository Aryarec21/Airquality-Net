import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/aqi_level.dart';
import '../../core/widgets/day_selector.dart';
import '../../data/sensor_points.dart';
import '../../state/app_state.dart';

const _noData = Color(0xFF9DB3B0);

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final d = state.selectedDay;
    const blockName = 'Blok';
    final dayLabel = state.hasData ? state.day.longLabel : 'belum ada data';
    final picked = state.selectedPoint;

    // Status tiap titik pada hari terpilih (null = belum ada data)
    final levels = <AqiLevel?>[
      for (final p in sensorPoints) state.pointForecast(p.id, d)?.level,
    ];
    final nBaik = levels.where((l) => l == AqiLevel.baik).length;
    final nSedang = levels.where((l) => l == AqiLevel.sedang).length;
    final nBahaya = levels.where((l) => l == AqiLevel.berbahaya).length;
    final nKosong = levels.where((l) => l == null).length;

    final sel = sensorPoints[picked];
    final selF = state.pointForecast(sel.id, d);
    final selW = state.pointWeather(sel.id, d);
    final selLevel = selF?.level;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Text('Peta Kualitas Udara',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('$blockName · ${sensorPoints.length} titik sensor · $dayLabel',
              style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 14),
          DaySelector(
            selected: state.selectedDay,
            onSelected: (i) => context.read<AppState>().selectDay(i),
            filled: true,
          ),
          const SizedBox(height: 14),
          AspectRatio(
            aspectRatio: 1080 / 1352,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE4EEEC),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: LayoutBuilder(
                  builder: (context, c) {
                    return Stack(
                      children: [
                        Positioned.fill(child: CustomPaint(painter: _GridPainter())),
                        Positioned(
                          left: 12,
                          top: 10,
                          child: Text(blockName,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.muted)),
                        ),
                        for (var i = 0; i < sensorPoints.length; i++)
                          Positioned(
                            left: sensorPoints[i].x * c.maxWidth - 20,
                            top: sensorPoints[i].y * c.maxHeight - 20,
                            child: _Dot(
                              number: i + 1,
                              level: levels[i],
                              selected: i == picked,
                              onTap: () => context.read<AppState>().selectPoint(i),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _Count(level: AqiLevel.baik, n: nBaik)),
              const SizedBox(width: 8),
              Expanded(child: _Count(level: AqiLevel.sedang, n: nSedang)),
              const SizedBox(width: 8),
              Expanded(child: _Count(level: AqiLevel.berbahaya, n: nBahaya)),
            ],
          ),
          if (nKosong > 0) ...[
            const SizedBox(height: 8),
            Text('$nKosong titik belum memiliki data prediksi (abu-abu).',
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: selF == null || selLevel == null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sel.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text('Belum ada data prediksi untuk ${sel.name} (${sel.id}).',
                          style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.body)),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(sel.name,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: selLevel.soft,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(selLevel.label,
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: selLevel.softText)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Debu ${selF.gp2yRaw}',
                          style: TextStyle(
                              fontSize: 28, fontWeight: FontWeight.w800, color: selLevel.color)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _Stat(label: 'Gas (MQ135)', value: '${selF.mq135}'),
                          if (selW != null) ...[
                            _Stat(label: 'Suhu', value: '${selW.tempC}°C'),
                            _Stat(label: 'Kelembapan', value: '${selW.humidity}%'),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(selLevel.advice,
                          style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.body)),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: () => context.push(Routes.detailBlok),
              child: const Text('Lihat detail titik →'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final int number;
  final AqiLevel? level; // null = belum ada data
  final bool selected;
  final VoidCallback onTap;
  const _Dot({
    required this.number,
    required this.level,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = level?.color ?? _noData;
    final textColor = level?.onColor ?? Colors.white;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: selected ? 38 : 30,
            height: selected ? 38 : 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: selected ? 4 : 3),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.45),
                  blurRadius: selected ? 14 : 6,
                  spreadRadius: selected ? 4 : 1,
                ),
              ],
            ),
            child: Text('$number',
                style: TextStyle(
                    fontSize: selected ? 15 : 13,
                    fontWeight: FontWeight.w800,
                    color: textColor)),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  final AqiLevel level;
  final int n;
  const _Count({required this.level, required this.n});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: level.soft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text('$n',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: level.softText)),
          Text(level.label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: level.softText)),
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFCFE0DD)
      ..strokeWidth = 1;
    for (var i = 1; i < 6; i++) {
      canvas.drawLine(Offset(size.width * i / 6, 0), Offset(size.width * i / 6, size.height), p);
      canvas.drawLine(Offset(0, size.height * i / 6), Offset(size.width, size.height * i / 6), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
