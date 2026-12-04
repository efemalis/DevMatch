import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';

import 'screens/home_discovery_screen.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';
import 'theme/devmatch_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb && Platform.isWindows) {
    await Window.initialize();
  }

  await ApiService.initSession();

  runApp(const DevMatchApp());
}

class DevMatchApp extends StatefulWidget {
  const DevMatchApp({super.key});

  @override
  State<DevMatchApp> createState() => _DevMatchAppState();
}

class _DevMatchAppState extends State<DevMatchApp> {
  @override
  void initState() {
    super.initState();
    if (!kIsWeb && Platform.isWindows) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await Window.setEffect(
          effect: WindowEffect.acrylic,
          color: const Color(0x44222226),
          dark: true,
        );
      });
    }
  }

  ThemeData _applyOutfit(ThemeData base) {
    final isWindows = !kIsWeb && Platform.isWindows;
    return base.copyWith(
      scaffoldBackgroundColor: isWindows ? Colors.transparent : null,
      textTheme: base.textTheme.apply(fontFamily: 'Outfit'),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Outfit'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DevMatch',
      debugShowCheckedModeBanner: false,
      color: Colors.transparent,
      theme: _applyOutfit(DevMatchTheme.build(Brightness.light)),
      darkTheme: _applyOutfit(DevMatchTheme.build(Brightness.dark)),
      themeMode: ThemeMode.dark,
      home: ApiService.isLoggedIn
          ? HomeDiscoveryScreen(isCompany: ApiService.isCompany)
          : const LoginScreen(),
    );
  }
}