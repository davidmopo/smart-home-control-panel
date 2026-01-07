// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/device_provider.dart';
import 'screens/dashboard_screen.dart';
import 'services/api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Edge-to-edge UI (modern Android/iOS look)
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Optional: lock to portrait (uncomment if you want to force portrait mode)
  // await SystemChrome.setPreferredOrientations([
  //   DeviceOrientation.portraitUp,
  // ]);

  // Load persisted Home Assistant config before the first frame
  try {
    await ApiService.loadHAConfig();
  } catch (e) {
    debugPrint('Failed to load HA config: $e');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DeviceProvider(),
      child: MaterialApp(
        title: 'Smart Home',
        debugShowCheckedModeBanner: false,

        // ── Theme ───────────────────────────────────────────────────────────
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: Colors.grey.shade50,
          cardTheme: CardThemeData(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          listTileTheme: const ListTileThemeData(
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          ),
          appBarTheme: const AppBarTheme(
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
          ),
        ),

        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: Brightness.dark,
          ),
        ),

        themeMode: ThemeMode.system, // follows system dark/light mode

        // ── Responsiveness & Accessibility ─────────────────────────────────
        builder: (context, child) {
          final mediaQuery = MediaQuery.of(context);

          // Clamp text scaling to prevent extreme sizes (accessibility + layout)
          double scale = mediaQuery.textScaler.scale(1.0);
          scale = scale.clamp(0.85, 1.35); // reasonable range

          return MediaQuery(
            data: mediaQuery.copyWith(
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          );
        },

        home: const DashboardScreen(),
      ),
    );
  }
}