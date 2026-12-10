import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/forecast_day.dart';
import '../../state/app_state.dart';
import '../theme/app_colors.dart';

/// Deretan 7 chip hari. Dipakai di Beranda, Peta, dan Detail Blok.
/// [filled] = true  -> gaya teal terisi (Peta/Detail)
/// [filled] = false -> gaya putih berbingkai (Beranda)
class DaySelector extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;
  final bool showLevelDot;
  final bool filled;

  const DaySelector({
    super.key,
    required this.selected,
    required this.onSelected,
    this.showLevelDot = false,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final forecast = context.watch<AppState>().forecast;
    return Row(
      children: [
        for (var i = 0; i < forecast.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
              child: _DayChip(
                day: forecast[i],
                selected: i == selected,
                showLevelDot: showLevelDot,
                filled: filled,
                onTap: () => onSelected(i),
              ),
            ),
          ),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  final ForecastDay day;
  final bool selected;
  final bool showLevelDot;
  final bool filled;
  final VoidCallback onTap;

  const _DayChip({
    required this.day,
    required this.selected,
    required this.showLevelDot,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {

    final Color bg;
    final Color border;
    final Color fg;
    if (filled) {
      bg = selected ? AppColors.teal : AppColors.chip;
      border = selected ? AppColors.teal : AppColors.border;
      fg = selected ? Colors.white : AppColors.ink;
    } else {
      bg = selected ? Colors.white : AppColors.chip;
      border = selected ? AppColors.ink : AppColors.border;
      fg = AppColors.ink;
    }

    return Semantics(
      button: true,
      selected: selected,
      label: '${day.longLabel}, debu ${day.aqi}, ${day.level.label}',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: showLevelDot ? 68 : 52,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border, width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(day.shortName,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
              const SizedBox(height: 2),
              Text('${day.date}',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: fg)),
              if (showLevelDot) ...[
                const SizedBox(height: 3),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: day.level.color, shape: BoxShape.circle),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}