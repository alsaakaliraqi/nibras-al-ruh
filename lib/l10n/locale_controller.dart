import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'strings.dart';

/// اختيار اللغة: null = لغة الجهاز. يُحفظ على الجهاز فقط.
class LocaleController extends ValueNotifier<Locale?> {
  LocaleController() : super(null);
  static const _key = 'lang';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final c = p.getString(_key);
    value = c == null ? null : Locale(c);
  }

  Future<void> set(String? code) async {
    final p = await SharedPreferences.getInstance();
    if (code == null) {
      await p.remove(_key);
    } else {
      await p.setString(_key, code);
    }
    value = code == null ? null : Locale(code);
  }

  static String resolveCode(String? code) => resolve(
          code == null ? null : Locale(code),
          WidgetsBinding.instance.platformDispatcher.locales)
      .languageCode;

  /// يحدد اللغة الفعلية: الاختيار اليدوي، وإلا لغة الجهاز إن كانت مدعومة، وإلا الإنكليزية
  static Locale resolve(Locale? chosen, List<Locale>? device) {
    if (chosen != null) return chosen;
    for (final d in device ?? const <Locale>[]) {
      var code = d.languageCode;
      if (code == 'ku') code = 'ckb';
      if (supportedLangs.any((l) => l.code == code)) return Locale(code);
    }
    return const Locale(fallbackLang);
  }
}

/// الكردية (ckb) غير مدعومة بترجمات أدوات Flutter المدمجة، فنستخدم العربية لتلك الأدوات فقط.
/// نمرّر نوع الـ delegate الأصلي (type) حتى يلكاه Flutter بنفس المفتاح.
class FallbackDelegate extends LocalizationsDelegate<dynamic> {
  final LocalizationsDelegate<dynamic> base;
  const FallbackDelegate(this.base);

  @override
  Type get type => base.type;

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'ckb' || base.isSupported(locale);

  @override
  Future<dynamic> load(Locale locale) =>
      base.load(locale.languageCode == 'ckb' ? const Locale('ar') : locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<dynamic> old) => false;
}
