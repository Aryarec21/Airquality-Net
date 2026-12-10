import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';

/// Tampilan saat tidak ada internet: data terakhir dari cache.
class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final day = context.watch<AppState>().forecast.first; // data tersimpan terakhir
    final level = day.level;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 22, color: AppColors.yellow),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tidak ada koneksi internet',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
                          SizedBox(height: 1),
                          Text('Menampilkan data tersimpan · diperbarui 15 Okt, 08.40',
                              style: TextStyle(
                                  color: Color(0xFFB8CFCC), fontSize: 11, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              const Text('Lokasi terakhir',
                  style: TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              const Text('Area Kampus',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),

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
                          const Flexible(
                            child: Text('Kamis, 15 Okt (data cache)',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text('Tersimpan',
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700, color: level.softText)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${day.aqi}',
                              style: const TextStyle(
                                  fontSize: 64, fontWeight: FontWeight.w800, height: 0.9, letterSpacing: -2)),
                          const SizedBox(width: 12),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Debu',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                Text(level.label,
                                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text('${'Data ini mungkin sudah tidak terbaru.'}',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, height: 1.45)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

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
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: () => context.go(Routes.home),
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  label: const Text('Coba sambungkan lagi'),
                  style: FilledButton.styleFrom(
                    textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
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