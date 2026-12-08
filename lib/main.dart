import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations;
import 'package:material_ui/material_ui.dart';

import 'l10n/locale_controller.dart';
import 'l10n/strings.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

final localeController = LocaleController();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await localeController.load();
  runApp(const NibrasApp());
}

class NibrasApp extends StatelessWidget {
  const NibrasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: localeController,
      builder: (context, chosen, _) {
        final device = WidgetsBinding.instance.platformDispatcher.locales;
        final locale = LocaleController.resolve(chosen, device);
        final rtl = S(locale.languageCode).rtl;
        return MaterialApp(
          title: 'نبراس الروح',
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: [for (final l in supportedLangs) Locale(l.code)],
          localizationsDelegates: const [
            FallbackDelegate(GlobalMaterialLocalizations.delegate),
            FallbackDelegate(GlobalWidgetsLocalizations.delegate),
            // ignore: deprecated_member_use
            FallbackDelegate(GlobalCupertinoLocalizations.delegate),
          ],
          theme: NibrasTheme.light(),
          builder: (context, child) => Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: child!,
          ),
          home: const HomeScreen(),
        );
      },
    );
  }
}
