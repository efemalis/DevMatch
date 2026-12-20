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
      builder: (context, child) => _DemoModeBadge(child: child),
      home: ApiService.isLoggedIn
          ? HomeDiscoveryScreen(isCompany: ApiService.isCompany)
          : const LoginScreen(),
    );
  }
}

/// Demo modundayken her ekranın üstünde görünen "DEMO MODU" etiketi.
class _DemoModeBadge extends StatelessWidget {
  const _DemoModeBadge({required this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ApiService.demoMode,
      builder: (context, isDemo, _) {
        final content = child ?? const SizedBox.shrink();
        if (!isDemo) return content;
        return Stack(
          children: [
            content,
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: IgnorePointer(
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xE6F59E0B),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'DEMO MODU · örnek veri',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1300),
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
