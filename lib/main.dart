import 'package:flutter/material.dart';
import 'dart:ui' show PointerDeviceKind;
import 'package:provider/provider.dart';
import 'package:echoread/theme.dart';
import 'package:echoread/providers/app_provider.dart';
import 'package:echoread/providers/audio_provider.dart';
import 'package:echoread/providers/auth_provider.dart';
import 'package:echoread/providers/books_provider.dart';
import 'package:echoread/providers/achievements_provider.dart';
import 'package:echoread/screens/splash_screen.dart';
import 'package:echoread/supabase/supabase_config.dart';
import 'package:echoread/providers/billing_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase
  await SupabaseConfig.initialize();
  
  runApp(const EchoreadApp());
}

class EchoreadApp extends StatelessWidget {
  const EchoreadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProvider(create: (_) => AudioProvider()),
        ChangeNotifierProvider(create: (_) => BooksProvider()),
        ChangeNotifierProvider(create: (_) => AchievementsProvider()),
        // Billing provider (RevenueCat). Initialized in Splash after AppProvider init
        ChangeNotifierProvider(create: (_) => BillingProvider()),
      ],
      child: Consumer<AppProvider>(
        builder: (context, appProvider, child) {
          return MaterialApp(
            title: 'Echoread - Baca lebih cerdas bukan lebih lama',
            debugShowCheckedModeBanner: false,
            theme: lightTheme,
            darkTheme: darkTheme,
            themeMode: appProvider.currentUser?.preferences.darkMode == true 
                ? ThemeMode.dark 
                : ThemeMode.light,
            // Enable drag-to-scroll with mouse/trackpad on web/desktop
            scrollBehavior: const MaterialScrollBehavior().copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.stylus,
                PointerDeviceKind.invertedStylus,
                PointerDeviceKind.trackpad,
              },
            ),
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
