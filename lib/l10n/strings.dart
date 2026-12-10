// نصوص الواجهة. كل لغة بملف مستقل داخل langs/ ، وهنا التسجيل والدوال المشتركة.
// لإضافة لغة: أنشئ langs/<code>.dart ثم أضفها لـ supportedLangs و _packs.
// نصوص المناسبات والأدعية تبقى بالعربي حتى تتوفر ترجمات معتمدة.

import 'package:flutter/widgets.dart';

import 'lang_pack.dart';
import 'langs/ar.dart';
import 'langs/ckb.dart';
import 'langs/de.dart';
import 'langs/en.dart';
import 'langs/fa.dart';
import 'langs/tr.dart';

class AppLang {
  final String code;
  final String nativeName;
  final bool rtl;
  const AppLang(this.code, this.nativeName, this.rtl);
}

const supportedLangs = [
  AppLang('ar', 'العربية', true),
  AppLang('en', 'English', false),
  AppLang('de', 'Deutsch', false),
  AppLang('fa', 'فارسی', true),
  AppLang('tr', 'Türkçe', false),
  AppLang('ckb', 'کوردی (سۆرانی)', true),
];

const packs = <String, LangPack>{
  'ar': arPack,
  'en': enPack,
  'de': dePack,
  'fa': faPack,
  'tr': trPack,
  'ckb': ckbPack,
};

/// اللغة الاحتياطية للأجهزة بلغة غير مدعومة
const fallbackLang = 'en';

/// مفاتيح مسموح تكون فارغة بلغة معينة (مثلاً ملاحظة "النصوص بالعربي" ما لها معنى بالعربي)
const allowedEmpty = {'eventsArabicNote': {'ar'}};

class S {
  final String lang;
  const S(this.lang);

  static S of(BuildContext context) =>
      S(Localizations.localeOf(context).languageCode);

  LangPack get _p => packs[lang] ?? packs[fallbackLang]!;

  bool get rtl =>
      supportedLangs.firstWhere((l) => l.code == lang, orElse: () => supportedLangs[1]).rtl;

  String t(String key, {Object? n}) {
    final v = _p.strings[key] ?? packs[fallbackLang]!.strings[key] ?? key;
    return n == null ? v : v.replaceAll('{n}', '$n');
  }

  String weekday(int weekday) => _p.weekdays[weekday - 1];
  String gMonth(int m) => _p.gregorianMonths[m - 1];
  String hMonth(int m) => _p.hijriMonths[m - 1];

  /// "بعد يومين" وأخواتها حسب قواعد كل لغة
  String inDays(int d) {
    if (d == 0) return t('today');
    if (d == 1) return t('tomorrow');
    switch (lang) {
      case 'ar':
        if (d == 2) return 'بعد يومين';
        if (d <= 10) return 'بعد $d أيام';
        return 'بعد $d يوماً';
      case 'de':
        return 'In $d Tagen';
      case 'fa':
        return '$d روز دیگر';
      case 'tr':
        return '$d gün sonra';
      case 'ckb':
        return 'دوای $d ڕۆژ';
      default:
        return 'In $d days';
    }
  }
}
