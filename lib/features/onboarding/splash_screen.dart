import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../state/settings_state.dart';

// Ubah dua baris ini bila nama/folder logo atau warna latar splash Anda berbeda.
const _logoAsset = 'assets/images/logo_splash.png';
const _latar = Colors.white;

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final bool _sudah;

  @override
  void initState() {
    super.initState();
    _sudah = context.read<SettingsState>().onboardingDone;
    if (_sudah) {
      // Pengguna lama: langsung ke Beranda, tidak perlu onboarding dan izin lagi.
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) context.go(Routes.home);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _latar,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                _logoAsset,
                width: 240,
                height: 240,
                errorBuilder: (_, __, ___) => Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.teal,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Icon(Icons.air_rounded, size: 52, color: Colors.white),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Prediksi kualitas udara per titik,\nperingatan dini untuk Anda',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.body,
                  fontSize: 15,
                  height: 1.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 80),
              if (!_sudah)
                FilledButton(
                  onPressed: () => context.go(Routes.onboarding),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 36),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  child: const Text('Mulai'),
                )
              else
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.teal),
                ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
