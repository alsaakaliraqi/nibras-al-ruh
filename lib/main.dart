import 'package:material_ui/material_ui.dart';

import 'l10n/locale_controller.dart';
import 'l10n/strings.dart';
import 'data/hijri_offset.dart';
import 'engine/prayer_calc.dart';
import 'services/prayer_notifications.dart';
import 'ui/dedication_screen.dart';
import 'ui/theme.dart';

final localeController = LocaleController();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await localeController.load();
  await PrayerCalc.instance.load();
  await HijriOffset.instance.load();
  await PrayerNotifications.instance.init();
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
          title: 'نبراس المسلم',
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: [for (final l in supportedLangs) Locale(l.code)],
          localizationsDelegates: [
            for (final d in GlobalMaterialLocalizations.delegates)
              FallbackDelegate(d),
          ],
          theme: NibrasTheme.light(),
          builder: (context, child) => Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: child!,
          ),
          home: const DedicationScreen(),
        );
      },
    );
  }
}
