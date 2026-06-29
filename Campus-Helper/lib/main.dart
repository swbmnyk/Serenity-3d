import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'cart_provider.dart';
import 'auth_provider.dart';
import 'theme_provider.dart';
import 'unread_provider.dart';

import 'app_start_decider.dart';
import 'map_screen.dart'; 
import 'splash_screen.dart'; 
import 'local_notifications.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalNotifications.init();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
  ));

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {

    const Color primaryAccent = Color(0xFF6366F1); 
    const Color darkBackground = Color(0xFF020617);
    const Color darkSurface = Color(0xFF0F172A);

    final ThemeData lightTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryAccent,
        primary: primaryAccent,
        surface: Colors.white,
        surfaceContainerLowest: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFFF1F5F9), 
      appBarTheme: _appBarTheme(Brightness.light),
      elevatedButtonTheme: _buttonTheme(primaryAccent),
      inputDecorationTheme: _inputTheme(Brightness.light, primaryAccent),
      cardTheme: _cardThemeData(),
      dividerTheme: DividerThemeData(color: Colors.grey.withOpacity(0.1)),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      ),
    );

    final ThemeData darkTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryAccent,
        brightness: Brightness.dark,
        primary: primaryAccent,
        surface: darkSurface,
      ),
      scaffoldBackgroundColor: darkBackground,
      appBarTheme: _appBarTheme(Brightness.dark),
      elevatedButtonTheme: _buttonTheme(primaryAccent),
      inputDecorationTheme: _inputTheme(Brightness.dark, primaryAccent),
      cardTheme: _cardThemeData().copyWith(color: darkSurface),
      dividerTheme: const DividerThemeData(color: Colors.white10),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: darkSurface,
        surfaceTintColor: darkSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      ),
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => UnreadProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Campus Helper',
            themeMode: themeProvider.themeMode,
            theme: lightTheme,
            darkTheme: darkTheme,

            home: const SplashScreen(), 

            routes: {
              '/decider': (context) => const AppStartDecider(),
              '/map': (context) => const CampusMapScreen(),
            },
          );
        },
      ),
    );
  }

  static AppBarTheme _appBarTheme(Brightness brightness) {
    bool isDark = brightness == Brightness.dark;
    return AppBarTheme(
      centerTitle: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        color: isDark ? Colors.white : Colors.black,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.5,
      ),
      iconTheme: IconThemeData(
        color: isDark ? Colors.white : Colors.black,
      ),
    );
  }

  static ElevatedButtonThemeData _buttonTheme(Color primary) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    );
  }

  static InputDecorationTheme _inputTheme(Brightness b, Color p) {
    final bool isDark = b == Brightness.dark;
    return InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      contentPadding: const EdgeInsets.all(18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16), 
        borderSide: BorderSide.none
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p, width: 2),
      ),
      hintStyle: TextStyle(color: isDark ? Colors.white38 : Colors.grey),
    );
  }

  static CardThemeData _cardThemeData() => CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
      );
}