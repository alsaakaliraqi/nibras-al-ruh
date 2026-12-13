// محرك مواقيت الصلاة والقبلة - حسب معاملات مكتب السيد السيستاني (المركز الفلكي nojumi.org)
// بدون أي مكتبة خارجية. كل المعاملات بمكان واحد حتى تتعدل بسهولة بعد مراجعة المكتب.
//
// معايَر على جدول nojumi.org الرسمي لمحافظة ذي قار، سنة 2026 كاملة (365 يوم):
// الفجر 18°، المغرب 3.75° تحت الأفق، الظهر = الزوال + دقيقة، منتصف الليل الشرعي = نص (الغروب ← الفجر).
// النتيجة: ~68–92% مطابقة بالدقيقة، و~99% ضمن ±1 دقيقة.
// يحتاج تأكيد من المكتب: زاوية المغرب، احتياط الظهر، احتياط الفجر، خطوط العرض العالية.

import 'dart:math' as math;

class SistaniParams {
  final double fajrAngle; // 18.0 حسب المكتب
  final double maghribAngle; // 3.75 (معايَر)
  final int? maghribMinutesAfterSunset; // null = نستخدم الزاوية
  final double dhuhrOffsetMinutes; // 1.0 (معايَر)
  final int fajrPrecautionMinutes; // 0 افتراضياً، اختياري للمستخدم
  final double sunAltitudeAtHorizon; // -0.833 (انكسار + نصف قرص الشمس)

  const SistaniParams({
    this.fajrAngle = 18.0,
    this.maghribAngle = 3.75,
    this.maghribMinutesAfterSunset,
    this.dhuhrOffsetMinutes = 1.0,
    this.fajrPrecautionMinutes = 0,
    this.sunAltitudeAtHorizon = -0.833,
  });
}

class PrayerTimes {
  final DateTime? fajr, sunrise, dhuhr, sunset, maghrib, midnight;
  const PrayerTimes(
      {this.fajr, this.sunrise, this.dhuhr, this.sunset, this.maghrib, this.midnight});
}

class SistaniEngine {
  static const double kaabaLat = 21.422487;
  static const double kaabaLng = 39.826206;

  final SistaniParams p;
  const SistaniEngine([this.p = const SistaniParams()]);

  static double _rad(double d) => d * math.pi / 180;
  static double _deg(double r) => r * 180 / math.pi;
  static double _fix(double a, double b) => a - b * (a / b).floorToDouble();

  /// يوم جولياني لمنتصف الليل UTC لتاريخ معين
  static double _julian(int y, int m, int d) {
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floor() + (30.6001 * (m + 1)).floor() + d + b - 1524.5;
  }

  /// ميل الشمس ومعادلة الزمن (خوارزمية NOAA / Meeus)
  static List<double> _sun(double jd) {
    final t = (jd - 2451545.0) / 36525;
    final l0 = _fix(280.46646 + t * (36000.76983 + 0.0003032 * t), 360);
    final m = 357.52911 + t * (35999.05029 - 0.0001537 * t);
    final e = 0.016708634 - t * (0.000042037 + 0.0000001267 * t);
    final c = math.sin(_rad(m)) * (1.914602 - t * (0.004817 + 0.000014 * t)) +
        math.sin(_rad(2 * m)) * (0.019993 - 0.000101 * t) +
        math.sin(_rad(3 * m)) * 0.000289;
    final omega = 125.04 - 1934.136 * t;
    final lambda = l0 + c - 0.00569 - 0.00478 * math.sin(_rad(omega));
    final eps0 = 23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60) / 60;
    final eps = eps0 + 0.00256 * math.cos(_rad(omega));
    final decl = _deg(math.asin(math.sin(_rad(eps)) * math.sin(_rad(lambda))));
    final y = math.pow(math.tan(_rad(eps / 2)), 2).toDouble();
    final eqtMin = 4 *
        _deg(y * math.sin(2 * _rad(l0)) -
            2 * e * math.sin(_rad(m)) +
            4 * e * y * math.sin(_rad(m)) * math.cos(2 * _rad(l0)) -
            0.5 * y * y * math.sin(4 * _rad(l0)) -
            1.25 * e * e * math.sin(2 * _rad(m)));
    return [decl, eqtMin / 60];
  }

  /// ساعات UTC (عشرية) للحظة يكون فيها ارتفاع الشمس = alt
  /// direction: -1 قبل الزوال، +1 بعده. يرجع null إذا الشمس ما توصل هالزاوية (خطوط عرض عالية)
  static double? _timeForAltitude(double jd0, double lat, double lng, double alt, int direction) {
    double t = direction < 0 ? 6 : 18; // تقدير أولي
    for (var i = 0; i < 4; i++) {
      final s = _sun(jd0 + t / 24);
      final noon = 12 - s[1] - lng / 15;
      final cosH = (math.sin(_rad(alt)) - math.sin(_rad(s[0])) * math.sin(_rad(lat))) /
          (math.cos(_rad(s[0])) * math.cos(_rad(lat)));
      if (cosH.abs() > 1) return null;
      final h = _deg(math.acos(cosH)) / 15;
      t = noon + direction * h;
    }
    return t;
  }

  static double _noonUtc(double jd0, double lng) {
    double t = 12;
    for (var i = 0; i < 3; i++) {
      t = 12 - _sun(jd0 + t / 24)[1] - lng / 15;
    }
    return t;
  }

  static DateTime? _toDate(DateTime dayUtc, double? hours) {
    if (hours == null) return null;
    return dayUtc.add(Duration(milliseconds: (hours * 3600000).round()));
  }

  /// يرجع الأوقات بتوقيت UTC، والواجهة تحولها للتوقيت المحلي
  PrayerTimes compute(DateTime date, double lat, double lng) {
    final dayUtc = DateTime.utc(date.year, date.month, date.day);
    final jd0 = _julian(date.year, date.month, date.day);

    final fajrH = _timeForAltitude(jd0, lat, lng, -p.fajrAngle, -1);
    final sunriseH = _timeForAltitude(jd0, lat, lng, p.sunAltitudeAtHorizon, -1);
    final dhuhrH = _noonUtc(jd0, lng) + p.dhuhrOffsetMinutes / 60;
    final sunsetH = _timeForAltitude(jd0, lat, lng, p.sunAltitudeAtHorizon, 1);
    final maghribH = p.maghribMinutesAfterSunset != null
        ? (sunsetH == null ? null : sunsetH + p.maghribMinutesAfterSunset! / 60)
        : _timeForAltitude(jd0, lat, lng, -p.maghribAngle, 1);

    // منتصف الليل الشرعي: نص المسافة بين الغروب وفجر اليوم التالي (يحتاج تأكيد من المكتب)
    final nextFajrH = _timeForAltitude(jd0 + 1, lat, lng, -p.fajrAngle, -1);
    double? midnightH;
    if (sunsetH != null && nextFajrH != null) {
      midnightH = sunsetH + ((nextFajrH + 24) - sunsetH) / 2;
    }

    final fajr = _toDate(dayUtc, fajrH)?.add(Duration(minutes: p.fajrPrecautionMinutes));
    return PrayerTimes(
      fajr: fajr,
      sunrise: _toDate(dayUtc, sunriseH),
      dhuhr: _toDate(dayUtc, dhuhrH),
      sunset: _toDate(dayUtc, sunsetH),
      maghrib: _toDate(dayUtc, maghribH),
      midnight: _toDate(dayUtc, midnightH),
    );
  }

  // أدوات فلكية مشتركة مع محرك المواقيت السنية (prayer_calc.dart)
  static double julian(int y, int m, int d) => _julian(y, m, d);
  static List<double> sun(double jd) => _sun(jd);
  static double? timeForAltitude(double jd0, double lat, double lng, double alt, int dir) =>
      _timeForAltitude(jd0, lat, lng, alt, dir);
  static double noonUtc(double jd0, double lng) => _noonUtc(jd0, lng);
  static DateTime? toDate(DateTime dayUtc, double? hours) => _toDate(dayUtc, hours);

  /// اتجاه القبلة بالدرجات من الشمال الجغرافي باتجاه عقارب الساعة
  static double qibla(double lat, double lng) {
    final dLng = _rad(kaabaLng - lng);
    final y = math.sin(dLng);
    final x = math.cos(_rad(lat)) * math.tan(_rad(kaabaLat)) - math.sin(_rad(lat)) * math.cos(dLng);
    return _fix(_deg(math.atan2(y, x)), 360);
  }

  /// المسافة للكعبة بالكيلومتر
  static double distanceToKaaba(double lat, double lng) {
    const r = 6371.0;
    final dLat = _rad(kaabaLat - lat), dLng = _rad(kaabaLng - lng);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(lat)) * math.cos(_rad(kaabaLat)) * math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(a));
  }
}
