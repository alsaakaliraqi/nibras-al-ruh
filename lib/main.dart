import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations;
import 'package:material_ui/material_ui.dart';

import 'ui/home_screen.dart';
import 'ui/theme.dart';

void main() => runApp(const NibrasApp());

class NibrasApp extends StatelessWidget {
  const NibrasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'نبراس الروح',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: NibrasTheme.light(),
      home: const HomeScreen(),
    );
  }
}
