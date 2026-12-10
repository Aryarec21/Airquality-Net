import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/routes.dart';
import '../../core/theme/app_colors.dart';

class _Step {
  final String title;
  final String desc;
  final IconData icon;
  final Color color;
  final String image; // dipakai bila file gambar ada, kalau tidak pakai ikon
  const _Step(this.title, this.desc, this.icon, this.color, this.image);
}

// Ganti path gambar bila nama/folder aset Anda berbeda.
const _steps = [
  _Step('Prediksi udara per titik',
      'Tujuh titik sensor IoT di satu blok kampus memantau debu, gas, suhu, dan kelembapan. Prediksi dihitung untuk tiap titik.',
      Icons.sensors_rounded, AppColors.teal, 'assets/images/onboarding_1.png'),
  _Step('Peringatan dini 3 hari',
      'Lihat prediksi kualitas udara tiga hari ke depan dan terima notifikasi di bilah notifikasi HP setiap 2 jam.',
      Icons.notifications_active_outlined, AppColors.red, 'assets/images/onboarding_2.png'),
  _Step('Saran kesehatan praktis',
      'Dapatkan langkah antisipasi sesuai kategori Aman, Sedang, atau Bahaya di titik yang Anda pantau.',
      Icons.favorite_border_rounded, AppColors.green, 'assets/images/onboarding_3.png'),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _steps.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) {
      context.go(Routes.izin);
    } else {
      _controller.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.go(Routes.izin),
                  child: const Text('Lewati',
                      style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _steps.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) {
                    final s = _steps[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          s.image,
                          width: 220,
                          height: 220,
                          errorBuilder: (_, __, ___) => Container(
                            width: 200,
                            height: 200,
                            decoration: BoxDecoration(
                                color: s.color, borderRadius: BorderRadius.circular(60)),
                            child: Icon(s.icon, size: 84, color: Colors.white),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(s.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2)),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(s.desc,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 15, height: 1.55, color: AppColors.body, fontWeight: FontWeight.w500)),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_steps.length, (i) {
                  final on = i == _index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: on ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: on ? AppColors.teal : const Color(0xFFB9CBC8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: _isLast ? AppColors.ink : AppColors.teal,
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  child: Text(_isLast ? 'Mulai Gunakan' : 'Lanjut'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
