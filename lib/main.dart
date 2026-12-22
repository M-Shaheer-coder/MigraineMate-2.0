import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'app.dart';
import 'core/theme/app_theme.dart';
import 'studio/style.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await Future.wait([ThemeController.load(), studio.load()]);
  Timer.periodic(
      const Duration(minutes: 1), (_) => studio.checkClock(DateTime.now()));
  runApp(const MigraineMateApp());
}
