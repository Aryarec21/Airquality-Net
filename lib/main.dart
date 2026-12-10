import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'data/prediction_engine.dart';
import 'data/prediction_repository.dart';
import 'firebase_options.dart'; // dibuat otomatis oleh `flutterfire configure`
import 'services/app_boot.dart';
import 'services/notification_service.dart';
import 'state/app_state.dart';
import 'state/settings_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotificationService.instance.init();
  final settings = await SettingsState.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppState(PredictionRepository())),
        ChangeNotifierProvider.value(value: settings),
        Provider(create: (_) => PredictionEngine()),
      ],
      child: const AppBoot(child: AirQualityApp()),
    ),
  );
}
