import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/aqi_level.dart';
import '../../services/notification_service.dart';

class NotificationHistoryScreen extends StatefulWidget {
  const NotificationHistoryScreen({super.key});

  @override
  State<NotificationHistoryScreen> createState() => _NotificationHistoryScreenState();
}

class _NotificationHistoryScreenState extends State<NotificationHistoryScreen> {
  AqiLevel? _filter; // null = Semua
  List<NotifEntry> _all = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    NotificationService.instance.history().then((v) {
      if (mounted) setState(() {
        _all = v;
        _loaded = true;
      });
    });
  }

  static const _bln = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
  static String _waktu(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final jam = '${two(d.hour)}.${two(d.minute)}';
    if (d.year == n.year && d.month == n.month && d.day == n.day) return 'Hari ini $jam';
    return '${d.day} ${_bln[d.month - 1]} $jam';
  }

  @override
  Widget build(BuildContext context) {
    final items = _filter == null ? _all : _all.where((n) => n.level == _filter).toList();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.canPop() ? context.pop() : context.go(Routes.home),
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
                  const Text('Riwayat Notifikasi',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 14),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _FilterChip(label: 'Semua', selected: _filter == null, onTap: () => setState(() => _filter = null)),
                  _FilterChip(label: 'Bahaya', selected: _filter == AqiLevel.berbahaya, onTap: () => setState(() => _filter = AqiLevel.berbahaya)),
                  _FilterChip(label: 'Sedang', selected: _filter == AqiLevel.sedang, onTap: () => setState(() => _filter = AqiLevel.sedang)),
                  _FilterChip(label: 'Aman', selected: _filter == AqiLevel.baik, onTap: () => setState(() => _filter = AqiLevel.baik)),
                ],
              ),
              const SizedBox(height: 14),

              Expanded(
                child: !_loaded
                    ? const Center(child: CircularProgressIndicator())
                    : items.isEmpty
                    ? const Center(
                        child: Text('Belum ada notifikasi. Aktifkan notifikasi di Pengaturan.',
                            style: TextStyle(color: AppColors.muted)))
                    : ListView.separated(
                        padding: const EdgeInsets.only(bottom: 20),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _NotifCard(item: items[i], time: _waktu(items[i].t)),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : AppColors.chip,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? AppColors.ink : AppColors.border, width: 2),
        ),
        child: Text(label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : AppColors.ink,
            )),
      ),
    );
  }
}

class _NotifCard extends StatelessWidget {
  final NotifEntry item;
  final String time;
  const _NotifCard({required this.item, required this.time});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.only(top: 3),
            decoration: BoxDecoration(color: item.level.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(item.title,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 8),
                    Text(time,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 3),
                Text(item.body,
                    style: const TextStyle(fontSize: 12, height: 1.45, color: AppColors.body)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}