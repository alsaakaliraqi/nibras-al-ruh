// نصوص الواجهة باللغات الست. نصوص المناسبات والأدعية تبقى بالعربي حتى تتوفر ترجمات معتمدة.
// الترجمات غير العربية تحتاج مراجعة من متحدث أصلي قبل النشر.

import 'package:flutter/widgets.dart';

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

const _t = <String, Map<String, String>>{
  'appSub': {'ar': 'Nibras Al-Ruh', 'en': 'Nibras Al-Ruh', 'de': 'Nibras Al-Ruh', 'fa': 'Nibras Al-Ruh', 'tr': 'Nibras Al-Ruh', 'ckb': 'Nibras Al-Ruh'},
  'nextPrayer': {'ar': 'الصلاة القادمة', 'en': 'Next prayer', 'de': 'Nächstes Gebet', 'fa': 'نماز بعدی', 'tr': 'Sıradaki namaz', 'ckb': 'نوێژی داهاتوو'},
  'fajr': {'ar': 'الفجر', 'en': 'Fajr', 'de': 'Fadschr', 'fa': 'صبح', 'tr': 'Sabah', 'ckb': 'بەیانی'},
  'sunrise': {'ar': 'الشروق', 'en': 'Sunrise', 'de': 'Sonnenaufgang', 'fa': 'طلوع آفتاب', 'tr': 'Güneş doğuşu', 'ckb': 'خۆرهەڵاتن'},
  'dhuhr': {'ar': 'الظهر', 'en': 'Dhuhr', 'de': 'Dhuhr', 'fa': 'ظهر', 'tr': 'Öğle', 'ckb': 'نیوەڕۆ'},
  'sunset': {'ar': 'الغروب', 'en': 'Sunset', 'de': 'Sonnenuntergang', 'fa': 'غروب آفتاب', 'tr': 'Güneş batışı', 'ckb': 'خۆرئاوابوون'},
  'maghrib': {'ar': 'المغرب', 'en': 'Maghrib', 'de': 'Maghrib', 'fa': 'مغرب', 'tr': 'Akşam', 'ckb': 'ئێوارە'},
  'midnight': {'ar': 'منتصف الليل الشرعي', 'en': 'Islamic midnight', 'de': 'Islamische Mitternacht', 'fa': 'نیمه‌شب شرعی', 'tr': 'Şer\'i gece yarısı', 'ckb': 'نیوەشەوی شەرعی'},
  'qibla': {'ar': 'القبلة', 'en': 'Qibla', 'de': 'Qibla', 'fa': 'قبله', 'tr': 'Kıble', 'ckb': 'قیبلە'},
  'distance': {'ar': 'على بعد {n} كم', 'en': '{n} km away', 'de': '{n} km entfernt', 'fa': 'فاصله {n} کیلومتر', 'tr': '{n} km uzaklıkta', 'ckb': '{n} کم دوورە'},
  'fromNorth': {'ar': 'من الشمال الجغرافي', 'en': 'from true north', 'de': 'von geografisch Nord', 'fa': 'از شمال جغرافیایی', 'tr': 'coğrafi kuzeyden', 'ckb': 'لە باکووری جوگرافییەوە'},
  'expected': {'ar': 'متوقع', 'en': 'Expected', 'de': 'Erwartet', 'fa': 'پیش‌بینی', 'tr': 'Tahmini', 'ckb': 'پێشبینی'},
  'today': {'ar': 'اليوم', 'en': 'Today', 'de': 'Heute', 'fa': 'امروز', 'tr': 'Bugün', 'ckb': 'ئەمڕۆ'},
  'tomorrow': {'ar': 'غداً', 'en': 'Tomorrow', 'de': 'Morgen', 'fa': 'فردا', 'tr': 'Yarın', 'ckb': 'سبەی'},
  'wiladah': {'ar': 'ولادة', 'en': 'Birth', 'de': 'Geburt', 'fa': 'ولادت', 'tr': 'Doğum', 'ckb': 'لەدایکبوون'},
  'shahadah': {'ar': 'شهادة', 'en': 'Martyrdom', 'de': 'Martyrium', 'fa': 'شهادت', 'tr': 'Şehadet', 'ckb': 'شەهادەت'},
  'wafat': {'ar': 'وفاة', 'en': 'Passing', 'de': 'Todestag', 'fa': 'وفات', 'tr': 'Vefat', 'ckb': 'کۆچی دوایی'},
  'eid': {'ar': 'عيد', 'en': 'Eid', 'de': 'Fest', 'fa': 'عید', 'tr': 'Bayram', 'ckb': 'جەژن'},
  'locating': {'ar': 'جاري تحديد موقعك…', 'en': 'Finding your location…', 'de': 'Standort wird ermittelt…', 'fa': 'در حال تعیین موقعیت…', 'tr': 'Konumunuz belirleniyor…', 'ckb': 'شوێنەکەت دیاری دەکرێت…'},
  'locOff': {'ar': 'خدمة الموقع مطفية. شغّلها من إعدادات الجهاز.', 'en': 'Location services are off. Turn them on in device settings.', 'de': 'Ortungsdienste sind aus. Bitte in den Einstellungen aktivieren.', 'fa': 'موقعیت مکانی خاموش است. از تنظیمات دستگاه روشن کنید.', 'tr': 'Konum servisleri kapalı. Cihaz ayarlarından açın.', 'ckb': 'خزمەتگوزاری شوێن کوژاوەتەوە. لە ڕێکخستنەکانی ئامێر داییبگیرسێنە.'},
  'locDenied': {'ar': 'نحتاج إذن الموقع حتى نحسب المواقيت والقبلة.', 'en': 'Location permission is needed to calculate prayer times and Qibla.', 'de': 'Standortberechtigung wird für Gebetszeiten und Qibla benötigt.', 'fa': 'برای محاسبه اوقات و قبله به اجازه موقعیت نیاز است.', 'tr': 'Namaz vakitleri ve kıble için konum izni gerekli.', 'ckb': 'بۆ هەژمارکردنی کاتەکان و قیبلە پێویستمان بە مۆڵەتی شوێنە.'},
  'locFailed': {'ar': 'تعذّر تحديد الموقع.', 'en': 'Could not determine location.', 'de': 'Standort konnte nicht ermittelt werden.', 'fa': 'تعیین موقعیت ممکن نشد.', 'tr': 'Konum belirlenemedi.', 'ckb': 'نەتوانرا شوێن دیاری بکرێت.'},
  'retry': {'ar': 'إعادة المحاولة', 'en': 'Retry', 'de': 'Erneut versuchen', 'fa': 'تلاش دوباره', 'tr': 'Tekrar dene', 'ckb': 'دووبارە هەوڵبدەرەوە'},
  'soon': {'ar': 'قريباً', 'en': 'Coming soon', 'de': 'Demnächst', 'fa': 'به‌زودی', 'tr': 'Yakında', 'ckb': 'بەم زووانە'},
  'tabHome': {'ar': 'الرئيسية', 'en': 'Home', 'de': 'Start', 'fa': 'خانه', 'tr': 'Ana sayfa', 'ckb': 'سەرەکی'},
  'tabCalendar': {'ar': 'التقويم', 'en': 'Calendar', 'de': 'Kalender', 'fa': 'تقویم', 'tr': 'Takvim', 'ckb': 'ساڵنامە'},
  'tabDuas': {'ar': 'الأدعية والزيارات', 'en': 'Duas & Ziyarat', 'de': 'Bittgebete', 'fa': 'ادعیه و زیارات', 'tr': 'Dualar ve Ziyaretler', 'ckb': 'دوعا و زیارەت'},
  'tabSettings': {'ar': 'الإعدادات', 'en': 'Settings', 'de': 'Einstellungen', 'fa': 'تنظیمات', 'tr': 'Ayarlar', 'ckb': 'ڕێکخستنەکان'},
  'source': {'ar': 'وفق مركز البحوث الفلكية – مكتب سماحة السيد السيستاني (دام ظله)\nيستحسن الاحتياط بعض الدقائق لصلاة الصبح', 'en': 'Per the Astronomical Research Center – Office of Grand Ayatollah Sistani\nA few minutes of precaution is advised for Fajr', 'de': 'Nach dem Astronomischen Forschungszentrum – Büro von Großayatollah Sistani\nFür Fadschr wird eine Vorsicht von einigen Minuten empfohlen', 'fa': 'طبق مرکز پژوهش‌های نجومی – دفتر حضرت آیت‌الله العظمی سیستانی\nاحتیاط چند دقیقه برای نماز صبح نیکوست', 'tr': 'Astronomik Araştırma Merkezi – Büyük Ayetullah Sistani Ofisi\'ne göre\nSabah namazı için birkaç dakika ihtiyat tavsiye edilir', 'ckb': 'بەپێی ناوەندی توێژینەوەی ئەستێرەناسی – نووسینگەی ئایەتوڵڵا سیستانی\nبۆ نوێژی بەیانی چەند خولەکێک ئیحتیات باشە'},
  'noFajr': {'ar': 'لا يتحقق الفجر الصادق في هذه الليلة بحسب أفق مدينتك.', 'en': 'True dawn does not occur tonight at your location\'s horizon.', 'de': 'Die echte Morgendämmerung tritt heute Nacht an Ihrem Ort nicht ein.', 'fa': 'امشب فجر صادق در افق شهر شما محقق نمی‌شود.', 'tr': 'Bu gece bulunduğunuz yerde gerçek fecir oluşmuyor.', 'ckb': 'ئەمشەو بەرەبەیانی ڕاستەقینە لە ئاسۆی شارەکەت ڕوونادات.'},
  'facing': {'ar': 'أنت باتجاه القبلة', 'en': 'You are facing the Qibla', 'de': 'Sie sind zur Qibla ausgerichtet', 'fa': 'رو به قبله هستید', 'tr': 'Kıbleye dönüksünüz', 'ckb': 'ڕووت لە قیبلەیە'},
  'turnRight': {'ar': 'استدر نحو اليمين {n}°', 'en': 'Turn right {n}°', 'de': '{n}° nach rechts drehen', 'fa': '{n}° به راست بچرخید', 'tr': '{n}° sağa dönün', 'ckb': '{n}° بەلای ڕاستدا بسوڕێوە'},
  'turnLeft': {'ar': 'استدر نحو اليسار {n}°', 'en': 'Turn left {n}°', 'de': '{n}° nach links drehen', 'fa': '{n}° به چپ بچرخید', 'tr': '{n}° sola dönün', 'ckb': '{n}° بەلای چەپدا بسوڕێوە'},
  'calibrate': {'ar': 'دقة البوصلة ضعيفة: حرّك الجهاز بشكل رقم 8 وابتعد عن المعادن', 'en': 'Low compass accuracy: move the device in a figure 8, away from metal', 'de': 'Geringe Kompassgenauigkeit: Gerät in Form einer 8 bewegen, fern von Metall', 'fa': 'دقت قطب‌نما کم است: دستگاه را به شکل ۸ حرکت دهید و از فلزات دور شوید', 'tr': 'Pusula hassasiyeti düşük: cihazı 8 şeklinde hareket ettirin, metalden uzak durun', 'ckb': 'وردی قیبلەنما کەمە: ئامێرەکە بە شێوەی ٨ بجووڵێنە و لە کانزا دووربکەوە'},
  'noCompass': {'ar': 'الجهاز ما بيه حساس بوصلة. استخدم الدرجة من الشمال.', 'en': 'This device has no compass sensor. Use the bearing from north.', 'de': 'Dieses Gerät hat keinen Kompass. Nutzen Sie die Gradzahl ab Nord.', 'fa': 'این دستگاه قطب‌نما ندارد. از زاویه نسبت به شمال استفاده کنید.', 'tr': 'Bu cihazda pusula yok. Kuzeyden açıyı kullanın.', 'ckb': 'ئەم ئامێرە قیبلەنمای نییە. پلە لە باکوورەوە بەکاربهێنە.'},
  'language': {'ar': 'اللغة', 'en': 'Language', 'de': 'Sprache', 'fa': 'زبان', 'tr': 'Dil', 'ckb': 'زمان'},
  'deviceLang': {'ar': 'لغة الجهاز', 'en': 'Device language', 'de': 'Gerätesprache', 'fa': 'زبان دستگاه', 'tr': 'Cihaz dili', 'ckb': 'زمانی ئامێر'},
  'eventsArabicNote': {'ar': '', 'en': 'Occasion texts are shown in Arabic until approved translations are available.', 'de': 'Anlässe werden bis zu geprüften Übersetzungen auf Arabisch angezeigt.', 'fa': 'متن مناسبت‌ها تا فراهم شدن ترجمه معتبر به عربی نمایش داده می‌شود.', 'tr': 'Onaylı çeviriler gelene kadar vesileler Arapça gösterilir.', 'ckb': 'دەقی بۆنەکان بە عەرەبی پیشان دەدرێن تا وەرگێڕانی پەسەندکراو بەردەست دەبێت.'},
  'ah': {'ar': 'هـ', 'en': 'AH', 'de': 'n. H.', 'fa': 'ق', 'tr': 'H', 'ckb': 'ک'},
};

const _weekdays = {
  'ar': ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'],
  'en': ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
  'de': ['Montag', 'Dienstag', 'Mittwoch', 'Donnerstag', 'Freitag', 'Samstag', 'Sonntag'],
  'fa': ['دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه', 'یکشنبه'],
  'tr': ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'],
  'ckb': ['دووشەممە', 'سێشەممە', 'چوارشەممە', 'پێنجشەممە', 'هەینی', 'شەممە', 'یەکشەممە'],
};

const _gMonths = {
  'ar': ['كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران', 'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول'],
  'en': ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
  'de': ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'],
  'fa': ['ژانویه', 'فوریه', 'مارس', 'آوریل', 'مه', 'ژوئن', 'ژوئیه', 'اوت', 'سپتامبر', 'اکتبر', 'نوامبر', 'دسامبر'],
  'tr': ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'],
  'ckb': ['کانوونی دووەم', 'شوبات', 'ئازار', 'نیسان', 'ئایار', 'حوزەیران', 'تەممووز', 'ئاب', 'ئەیلوول', 'تشرینی یەکەم', 'تشرینی دووەم', 'کانوونی یەکەم'],
};

const _hMonths = {
  'ar': ['محرم الحرام', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة', 'رجب', 'شعبان', 'شهر رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'],
  'en': ['Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani', 'Jumada al-Ula', 'Jumada al-Akhirah', 'Rajab', 'Shaban', 'Ramadan', 'Shawwal', 'Dhu al-Qadah', 'Dhu al-Hijjah'],
  'de': ['Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani', 'Dschumada al-Ula', 'Dschumada al-Achira', 'Radschab', 'Schaban', 'Ramadan', 'Schawwal', 'Dhu l-Qada', 'Dhu l-Hiddscha'],
  'fa': ['محرم', 'صفر', 'ربیع‌الاول', 'ربیع‌الثانی', 'جمادی‌الاول', 'جمادی‌الثانی', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذی‌القعده', 'ذی‌الحجه'],
  'tr': ['Muharrem', 'Safer', 'Rebiülevvel', 'Rebiülahir', 'Cemaziyelevvel', 'Cemaziyelahir', 'Recep', 'Şaban', 'Ramazan', 'Şevval', 'Zilkade', 'Zilhicce'],
  'ckb': ['موحەڕەم', 'سەفەر', 'ڕەبیعولئەووەل', 'ڕەبیعولئاخیر', 'جومادەلئوولا', 'جومادەلئاخیرە', 'ڕەجەب', 'شەعبان', 'ڕەمەزان', 'شەووال', 'زولقەعدە', 'زولحیججە'],
};

class S {
  final String lang;
  const S(this.lang);

  static S of(BuildContext context) =>
      S(Localizations.localeOf(context).languageCode);

  bool get rtl => supportedLangs.firstWhere((l) => l.code == lang).rtl;

  String t(String key, {Object? n}) {
    final v = _t[key]?[lang] ?? _t[key]?['ar'] ?? key;
    return n == null ? v : v.replaceAll('{n}', '$n');
  }

  String weekday(int weekday) => _weekdays[lang]![weekday - 1];
  String gMonth(int m) => _gMonths[lang]![m - 1];
  String hMonth(int m) => _hMonths[lang]![m - 1];

  /// "بعد يومين" وأخواتها حسب قواعد كل لغة
  String inDays(int d) {
    if (d == 0) return t('today');
    if (d == 1) return t('tomorrow');
    switch (lang) {
      case 'ar':
        if (d == 2) return 'بعد يومين';
        if (d <= 10) return 'بعد $d أيام';
        return 'بعد $d يوماً';
      case 'en':
        return 'In $d days';
      case 'de':
        return 'In $d Tagen';
      case 'fa':
        return '$d روز دیگر';
      case 'tr':
        return '$d gün sonra';
      default:
        return 'دوای $d ڕۆژ';
    }
  }
}
