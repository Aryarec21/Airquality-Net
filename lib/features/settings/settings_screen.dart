import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_toggle.dart';
import '../../services/notification_service.dart';
import '../../state/settings_state.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _toggleNotif(SettingsState s, bool v) async {
    if (v) {
      final ok = await NotificationService.instance.requestPermission();
      if (!ok) {
        _snack('Izin notifikasi ditolak. Aktifkan lewat Pengaturan HP > Aplikasi > Notifikasi.');
        await s.setNotifOn(false);
        return;
      }
    }
    await s.setNotifOn(v);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsState>();
    final perHari = 24 ~/ s.intervalHours;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Atur preferensi Anda',
                style: TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            const Text('Pengaturan', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            _Card(
              child: Column(
                children: [
                  _SwitchRow(
                    title: 'Notifikasi berkala',
                    desc: 'Ringkasan kualitas udara muncul di bilah notifikasi HP',
                    value: s.notifOn,
                    onChanged: (v) => _toggleNotif(s, v),
                  ),
                  const _Line(),
                  _SwitchRow(
                    title: 'Hanya Sedang & Bahaya',
                    desc: 'Lewati notifikasi saat kategori hari itu Aman',
                    value: s.onlyAlerts,
                    onChanged: s.notifOn ? (v) => s.setOnlyAlerts(v) : null,
                  ),
                  const _Line(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Jarak antar notifikasi',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(
                          'Setiap ${s.intervalHours} jam, mulai 06.00 sampai 24 jam ($perHari notifikasi/hari). Dimulai ulang tiap pagi.',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [1, 2, 3, 4]
                              .map((h) => ChoiceChip(
                                    label: Text('$h jam'),
                                    selected: s.intervalHours == h,
                                    onSelected: s.notifOn ? (_) => s.setInterval(h) : null,
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  const _Line(),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: FutureBuilder<String>(
                      key: ValueKey('${s.notifOn}${s.intervalHours}${s.onlyAlerts}'),
                      future: NotificationService.instance.statusJadwal(),
                      builder: (_, snap) => Text(
                        snap.data ?? 'Memeriksa jadwal...',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: s.notifOn
                            ? () async {
                                await NotificationService.instance.showTest();
                              }
                            : null,
                        icon: const Icon(Icons.notifications_active_outlined, size: 18),
                        label: const Text('Kirim notifikasi uji'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const _Card(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tentang aplikasi', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                    SizedBox(height: 8),
                    _InfoRow(label: 'Versi', value: '1.0.0'),
                    SizedBox(height: 8),
                    _InfoRow(label: 'Batas nilai debu', value: 'Aman ≤400 · Sedang 401–900 · Bahaya >900'),
                    SizedBox(height: 8),
                    _InfoRow(label: 'Data sensor', value: 'Debu (GP2Y), Gas (MQ135), Suhu, Kelembapan'),
                    SizedBox(height: 8),
                    _InfoRow(label: 'Cakupan', value: '7 titik sensor, 1 blok kampus'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: child,
      );
}

class _SwitchRow extends StatelessWidget {
  final String title;
  final String desc;
  final bool value;
  final ValueChanged<bool>? onChanged;
  const _SwitchRow({required this.title, required this.desc, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(desc, style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AppToggle(value: value, onChanged: onChanged ?? (_) {}, semanticLabel: title),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line();
  @override
  Widget build(BuildContext context) => const Divider(height: 1, color: Color(0xFFEDF2F1));
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ],
      );
}
