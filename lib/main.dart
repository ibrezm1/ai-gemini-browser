import 'package:flutter/material.dart';

import 'screens/browser_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GeminiBrowserApp());
}

class GeminiBrowserApp extends StatelessWidget {
  const GeminiBrowserApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Gemini Browser',
      home: BrowserScreen(),
    );
  }
}
