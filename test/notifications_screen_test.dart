import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nibras_al_muslim/l10n/locale_controller.dart';
import 'package:nibras_al_muslim/ui/notifications_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// يتأكد إن شاشة التنبيهات تنبني بكل اللغات (اكتشفنا سابقاً صفحة بيضاء بسبب ترجمات Flutter)
void main() {
  for (final code in ['ar', 'en', 'de', 'fa', 'tr', 'ckb']) {
    testWidgets('شاشة التنبيهات تنبني [$code]', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(code),
          supportedLocales: [Locale(code)],
          localizationsDelegates: [
            for (final d in GlobalMaterialLocalizations.delegates)
              FallbackDelegate(d),
          ],
          home: const NotificationsScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(AppBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
