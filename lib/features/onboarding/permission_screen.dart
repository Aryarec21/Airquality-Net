import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../services/notification_service.dart';
import '../../state/settings_state.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _busy = false;

  Future<void> _aktifkan() async {
    setState(() => _busy = true);
    final settings = context.read<SettingsState>();
    final ok = await NotificationService.instance.requestPermission();
    await settings.setNotifOn(ok);
    await settings.setOnboardingDone();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Izin ditolak. Notifikasi bisa diaktifkan nanti di menu Pengaturan.')));
    }
    context.go(Routes.home);
  }

  Future<void> _nanti() async {
    final s = context.read<SettingsState>();
    await s.setNotifOn(false);
    await s.setOnboardingDone();
    if (mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Aktifkan notifikasi agar tidak ketinggalan peringatan',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
              const SizedBox(height: 8),
              const Text(
                'Ringkasan kualitas udara kampus akan muncul di bilah notifikasi HP setiap 2 jam, dan dimulai ulang setiap pagi.',
                style: TextStyle(fontSize: 14, height: 1.55, color: AppColors.body, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                          color: const Color(0xFFFBD9D5), borderRadius: BorderRadius.circular(16)),
                      child: const Icon(Icons.notifications_none_rounded, color: AppColors.red, size: 26),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Notifikasi', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                          SizedBox(height: 2),
                          Text('Peringatan dini 3 hari, tiap 2 jam',
                              style: TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _busy ? null : _aktifkan,
                  style: FilledButton.styleFrom(
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  child: const Text('Aktifkan notifikasi'),
                ),
              ),
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _nanti,
                  child: const Text('Nanti saja',
                      style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
