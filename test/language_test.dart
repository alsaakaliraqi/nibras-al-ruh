import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nibras_al_muslim/l10n/locale_controller.dart';

// لغة التشغيل: الاختيار اليدوي أولاً، وإلا لغة الجهاز إن كانت مدعومة، وإلا الإنكليزية
void main() {
  test('لغة الجهاز المدعومة تُستخدم تلقائياً', () {
    expect(LocaleController.resolve(null, const [Locale('de', 'DE')]).languageCode, 'de');
    expect(LocaleController.resolve(null, const [Locale('ku')]).languageCode, 'ckb');
    expect(LocaleController.resolve(null, const [Locale('ar', 'IQ')]).languageCode, 'ar');
  });

  test('لغة جهاز غير مدعومة: الإنكليزية', () {
    expect(LocaleController.resolve(null, const [Locale('ja')]).languageCode, 'en');
    expect(LocaleController.resolve(null, const []).languageCode, 'en');
  });

  test('الاختيار اليدوي يتقدم على لغة الجهاز', () {
    expect(LocaleController.resolve(const Locale('fa'), const [Locale('de')]).languageCode, 'fa');
  });
}
