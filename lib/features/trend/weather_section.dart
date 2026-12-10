import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/weather_day.dart';
import '../../state/app_state.dart';

const _rainColor = Color(0xFF4A90C2);
const _selBg = Color(0xFFE6EFED);
const _chartHeight = 190.0;
const _barMax = 70.0;

IconData _iconFor(WeatherDay w) {
  switch (w.condition) {
    case 'Mendung / Lembap Tinggi':
      return Icons.cloud_rounded;
    case 'Cerah Terik':
      return Icons.wb_sunny_rounded;
    default:
      return Icons.wb_cloudy_rounded;
  }
}

class WeatherSection extends StatelessWidget {
  const WeatherSection({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final weather = state.weather;
    final forecast = state.forecast;
    final sel = weather[state.selectedDay];
    String tgl(int i) => forecast[i].longLabel.split(', ').last;
    final rentang = forecast.length < 2 ? tgl(0) : '${tgl(0)} – ${tgl(forecast.length - 1)}';
    final temps = [for (final w in weather) w.tempC];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Prediksi cuaca harian',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  Text(rentang,
                      style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  _Legend(color: AppColors.ink, label: 'Suhu (°C)', line: true),
                  SizedBox(width: 14),
                  _Legend(color: _rainColor, label: 'Kelembapan (%)'),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: _chartHeight,
                child: Stack(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < weather.length; i++)
                          Expanded(
                            child: _RainColumn(
                              w: weather[i],
                              label: forecast[i].longLabel,
                              selected: i == state.selectedDay,
                              onTap: () => context.read<AppState>().selectDay(i),
                            ),
                          ),
                      ],
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(painter: _TempPainter(temps, state.selectedDay)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < weather.length; i++)
                    Expanded(
                      child: Column(
                        children: [
                          Icon(_iconFor(weather[i]), size: 18, color: AppColors.muted),
                          const SizedBox(height: 2),
                          Text(forecast[i].shortName,
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.muted)),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _Mini(icon: Icons.thermostat_rounded, label: 'Suhu', value: '${sel.tempC}°C')),
            const SizedBox(width: 8),
            Expanded(child: _Mini(icon: Icons.opacity_rounded, label: 'Kelembapan', value: '${sel.humidity}%')),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: _Mini(icon: _iconFor(sel), label: 'Kondisi', value: sel.condition)),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFE6F1FA),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFBFD8EC)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pengaruh ke kualitas udara',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(sel.insight,
                  style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.body)),
            ],
          ),
        ),
      ],
    );
  }
}

class _RainColumn extends StatelessWidget {
  final WeatherDay w;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _RainColumn({required this.w, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final h = max(3.0, w.humidity / 100 * _barMax);

    return Semantics(
      button: true,
      selected: selected,
      label: '$label, ${w.tempC} derajat, kelembapan ${w.humidity} persen, ${w.condition}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? _selBg : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('${w.humidity}%',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _rainColor)),
              const SizedBox(height: 3),
              Container(
                width: 28,
                height: h,
                decoration: const BoxDecoration(
                  color: _rainColor,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(6),
                    bottom: Radius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }
}

class _TempPainter extends CustomPainter {
  final List<int> temps;
  final int selected;
  _TempPainter(this.temps, this.selected);

  @override
  void paint(Canvas canvas, Size size) {
    final n = temps.length;
    final minT = temps.reduce(min) - 1;
    final maxT = temps.reduce(max) + 1;
    const top = 30.0;
    const bottom = 100.0;

    double xOf(int i) => (i + 0.5) * size.width / n;
    double yOf(int t) => bottom - (t - minT) / (maxT - minT) * (bottom - top);

    final path = Path();
    for (var i = 0; i < n; i++) {
      final p = Offset(xOf(i), yOf(temps[i]));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    for (var i = 0; i < n; i++) {
      final c = Offset(xOf(i), yOf(temps[i]));
      final on = i == selected;
      canvas.drawCircle(c, on ? 6 : 4.5, Paint()..color = on ? AppColors.ink : Colors.white);
      canvas.drawCircle(
        c,
        on ? 6 : 4.5,
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: '${temps[i]}°',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy - 22));
    }
  }

  @override
  bool shouldRepaint(covariant _TempPainter old) =>
      old.selected != selected || old.temps != temps;
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  final bool line;
  const _Legend({required this.color, required this.label, this.line = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: line ? 16 : 10,
          height: line ? 3 : 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.body)),
      ],
    );
  }
}

class _Mini extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _Mini({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: _rainColor),
          const SizedBox(height: 4),
          Text(value,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(fontSize: 10, color: AppColors.muted, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
