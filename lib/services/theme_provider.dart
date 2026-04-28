import 'package:flutter/material.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode themeMode = ThemeMode.light;
  Locale locale = const Locale('en', '');

  static final lightTheme = ThemeData(
    brightness: Brightness.light,
    primaryColor: const Color(0xFF667EEA),
    scaffoldBackgroundColor: const Color(0xFFF8F9FE),
    cardColor: Colors.white.withOpacity(0.96),
    canvasColor: Colors.white,
    textTheme: const TextTheme(bodyLarge: TextStyle(color: Color(0xFF2D3142))),
  );

  static final darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: const Color(0xFF764BA2),
    scaffoldBackgroundColor: const Color(0xFF121212),
    cardColor: const Color(0xFF1E1E26),
    canvasColor: const Color(0xFF1E1E26),
    textTheme: const TextTheme(bodyLarge: TextStyle(color: Colors.white)),
  );

  void updateTheme(bool isDarkMode) {
    themeMode = isDarkMode ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  void setLanguage(String lang) {
    if (lang == 'Malay') locale = const Locale('ms', '');
    else if (lang == 'Chinese') locale = const Locale('zh', '');
    else locale = const Locale('en', '');
    notifyListeners();
  }
}

final themeProvider = ThemeProvider();