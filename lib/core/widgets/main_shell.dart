import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../theme/app_colors.dart';

/// Kerangka 4 tab utama: Beranda, Peta, Tren, Pengaturan.
class MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const MainShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      // Beranda dan Peta tetap tampil (kosong) walau data belum ada.
      // Hanya Tren (tab ke-3) yang butuh data, jadi hanya itu yang ditahan.
      body: (app.hasData || navigationShell.currentIndex != 2)
          ? navigationShell
          : _DataGate(loading: app.loading, error: app.error, onRetry: app.retry),
      bottomNavigationBar: _BottomBar(
        current: navigationShell.currentIndex,
        onTap: (i) => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
      ),
    );
  }
}

/// Tampil selama data belum datang dari Firestore
class _DataGate extends StatelessWidget {
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  const _DataGate({required this.loading, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: loading
              ? const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Memuat prediksi kualitas udara...',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.muted),
                    const SizedBox(height: 12),
                    Text(error ?? 'Data belum tersedia.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, height: 1.5)),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Item {
  final IconData icon;
  final String label;
  const _Item(this.icon, this.label);
}

const _items = [
  _Item(Icons.home_outlined, 'Beranda'),
  _Item(Icons.map_outlined, 'Peta'),
  _Item(Icons.bar_chart_rounded, 'Tren'),
  _Item(Icons.tune_rounded, 'Pengaturan'),
];

class _BottomBar extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 76,
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_items[i].icon,
                            size: 24,
                            color: i == current ? AppColors.teal : AppColors.muted),
                        const SizedBox(height: 4),
                        Text(
                          _items[i].label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: i == current ? FontWeight.w800 : FontWeight.w700,
                            color: i == current ? AppColors.teal : AppColors.muted,
                          ),
                        ),
                      ],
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