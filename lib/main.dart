import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/browser_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GeminiBrowserApp());
}

class GeminiBrowserApp extends StatefulWidget {
  const GeminiBrowserApp({Key? key}) : super(key: key);

  @override
  _GeminiBrowserAppState createState() => _GeminiBrowserAppState();

  static _GeminiBrowserAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_GeminiBrowserAppState>();
}

class _GeminiBrowserAppState extends State<GeminiBrowserApp> {
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDarkMode = prefs.getBool('dark_mode') ?? false;
    setState(() {
      _themeMode = isDarkMode ? ThemeMode.dark : ThemeMode.light;
    });
  }

  void changeTheme(ThemeMode themeMode) {
    setState(() {
      _themeMode = themeMode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gemini Browser',
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: _themeMode,
      home: const BrowserScreen(),
    );
  }
}
