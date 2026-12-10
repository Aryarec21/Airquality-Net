import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'core/routes.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/main_shell.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/onboarding/permission_screen.dart';
import 'features/onboarding/splash_screen.dart';
import 'features/map/block_detail_screen.dart';
import 'features/notifications/notification_history_screen.dart';
import 'features/offline/offline_screen.dart';
import 'features/map/map_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/trend/trend_screen.dart';

final _router = GoRouter(
  initialLocation: Routes.splash,
  routes: [
    // Di luar kerangka (tanpa bar bawah)
    GoRoute(path: Routes.splash, builder: (_, __) => const SplashScreen()),
    GoRoute(path: Routes.onboarding, builder: (_, __) => const OnboardingScreen()),
    GoRoute(path: Routes.izin, builder: (_, __) => const PermissionScreen()),

    // Di dalam kerangka (ada bar bawah, 4 tab)
    StatefulShellRoute.indexedStack(
      builder: (_, __, shell) => MainShell(navigationShell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: Routes.home, builder: (_, __) => const HomeScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: Routes.peta, builder: (_, __) => const MapScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: Routes.tren, builder: (_, __) => const TrendScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(path: Routes.pengaturan, builder: (_, __) => const SettingsScreen()),
        ]),
      ],
    ),

    // Layar penuh di luar kerangka (dikerjakan tahap 4 dan 6)
    GoRoute(path: Routes.detailBlok, builder: (_, __) => const BlockDetailScreen()),
GoRoute(path: Routes.riwayat, builder: (_, __) => const NotificationHistoryScreen()),
GoRoute(path: Routes.offline, builder: (_, __) => const OfflineScreen()),
  ],
);

class AirQualityApp extends StatelessWidget {
  const AirQualityApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'AIRQUALITY NET',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: _router,
      );
}