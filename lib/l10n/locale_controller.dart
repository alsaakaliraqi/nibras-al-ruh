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

  /// يحدد اللغة الفعلية: الاختيار اليدوي، وإلا لغة الجهاز إن كانت مدعومة، وإلا العربية
  static Locale resolve(Locale? chosen, List<Locale>? device) {
    if (chosen != null) return chosen;
    for (final d in device ?? const <Locale>[]) {
      var code = d.languageCode;
      if (code == 'ku') code = 'ckb';
      if (supportedLangs.any((l) => l.code == code)) return Locale(code);
    }
    return const Locale('ar');
  }
}

/// الكردية (ckb) غير مدعومة بترجمات أدوات Flutter المدمجة، فنستخدم العربية لتلك الأدوات فقط
class FallbackDelegate<T> extends LocalizationsDelegate<T> {
  final LocalizationsDelegate<T> base;
  const FallbackDelegate(this.base);

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'ckb' || base.isSupported(locale);

  @override
  Future<T> load(Locale locale) =>
      base.load(locale.languageCode == 'ckb' ? const Locale('ar') : locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<T> old) => false;
}
