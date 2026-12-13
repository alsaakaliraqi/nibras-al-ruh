// إعداد «المذهب» لمواقيت الصلاة.
// جعفري (الافتراضي): محرك مكتب السيد السيستاني كما هو.
// سني: الأوقات الخمسة بطريقة حساب يختارها المستخدم، وطريقة العصر (ظل المثل أو المثلين).
// المغرب عند الغروب، والفجر والعشاء حسب زوايا الطريقة المختارة.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sistani_times.dart';

/// طريقة حساب سنية: زاوية الفجر، وزاوية العشاء أو مدته بعد المغرب بالدقائق،
/// ودقائق احتياط تضاف للظهر والعصر والمغرب (كما في جداول بعض الأوقاف)
class SunniMethod {
  final String id;
  final double fajrAngle;
  final double? ishaAngle;
  final int? ishaMinutes;
  final int dhuhrAdd, asrAdd, maghribAdd, ishaAdd;
  const SunniMethod(this.id, this.fajrAngle,
      {this.ishaAngle,
      this.ishaMinutes,
      this.dhuhrAdd = 0,
      this.asrAdd = 0,
      this.maghribAdd = 0,
      this.ishaAdd = 0});

  static const all = [
    // ديوان الوقف السني – العراق: زوايا رابطة العالم الإسلامي مع احتياط الظهر والعصر والمغرب،
    // مطابقة لمواقيت موقع الديوان الرسمي dws.gov.iq لبغداد (كانون الأول 2026، والعشاء 6:20)
    SunniMethod('iraqWaqf', 18, ishaAngle: 17, dhuhrAdd: 5, asrAdd: 4, maghribAdd: 4, ishaAdd: 1),
    SunniMethod('mwl', 18, ishaAngle: 17), // رابطة العالم الإسلامي
    SunniMethod('ummAlQura', 18.5, ishaMinutes: 90), // أم القرى
    SunniMethod('egypt', 19.5, ishaAngle: 17.5), // الهيئة المصرية العامة للمساحة
    SunniMethod('karachi', 18, ishaAngle: 18), // جامعة العلوم الإسلامية بكراتشي
    SunniMethod('isna', 15, ishaAngle: 15), // الجمعية الإسلامية لأمريكا الشمالية
  ];

  static SunniMethod byId(String id) => all.firstWhere((m) => m.id == id, orElse: () => all.first);
}

/// مواقيت يوم واحد بترتيب العرض
class DayTimes {
  final DateTime? fajr, sunrise, dhuhr, asr, sunset, maghrib, isha, midnight;
  const DayTimes(
      {this.fajr, this.sunrise, this.dhuhr, this.asr, this.sunset, this.maghrib, this.isha, this.midnight});
  DateTime? operator [](String k) => switch (k) {
        'fajr' => fajr,
        'sunrise' => sunrise,
        'dhuhr' => dhuhr,
        'asr' => asr,
        'sunset' => sunset,
        'maghrib' => maghrib,
        'isha' => isha,
        'midnight' => midnight,
        _ => null,
      };
}

class SunniEngine {
  final SunniMethod method;
  final bool hanafiAsr; // ظل المثلين
  const SunniEngine(this.method, {this.hanafiAsr = false});

  static double _rad(double d) => d * math.pi / 180;
  static double _deg(double r) => r * 180 / math.pi;

  DayTimes compute(DateTime date, double lat, double lng) {
    final dayUtc = DateTime.utc(date.year, date.month, date.day);
    final jd0 = SistaniEngine.julian(date.year, date.month, date.day);
    const horizon = -0.833;
    final fajrH = SistaniEngine.timeForAltitude(jd0, lat, lng, -method.fajrAngle, -1);
    final sunriseH = SistaniEngine.timeForAltitude(jd0, lat, lng, horizon, -1);
    final noonH = SistaniEngine.noonUtc(jd0, lng);
    final sunsetH = SistaniEngine.timeForAltitude(jd0, lat, lng, horizon, 1);

    // العصر: طول الظل = (1 أو 2) + ظل الزوال
    final decl = SistaniEngine.sun(jd0 + noonH / 24)[0];
    final factor = hanafiAsr ? 2.0 : 1.0;
    final asrAlt = _deg(math.atan(1 / (factor + math.tan(_rad((lat - decl).abs())))));
    final asrH = SistaniEngine.timeForAltitude(jd0, lat, lng, asrAlt, 1);

    final ishaH = method.ishaMinutes != null
        ? (sunsetH == null ? null : sunsetH + method.ishaMinutes! / 60)
        : SistaniEngine.timeForAltitude(jd0, lat, lng, -method.ishaAngle!, 1);

    DateTime? d(double? h) => SistaniEngine.toDate(dayUtc, h);
    double? add(double? h, int m) => h == null ? null : h + m / 60;
    return DayTimes(
      fajr: d(fajrH),
      sunrise: d(sunriseH),
      dhuhr: d(noonH + (1 + method.dhuhrAdd) / 60), // دقيقة احتياط بعد الزوال + احتياط الطريقة
      asr: d(add(asrH, method.asrAdd)),
      maghrib: d(add(sunsetH, method.maghribAdd)),
      isha: d(add(ishaH, method.ishaAdd)),
    );
  }
}

/// إعدادات المذهب، محفوظة على الجهاز
class PrayerCalc extends ChangeNotifier {
  PrayerCalc._();

  /// إظهار الوضع السني (الافتراضي فيه طريقة ديوان الوقف السني – العراق)
  static const sunniEnabled = true;
  static final instance = PrayerCalc._();

  String madhhab = 'jafari'; // jafari | sunni
  String method = 'iraqWaqf';
  bool hanafiAsr = false;

  bool get sunni => madhhab == 'sunni';

  /// الصلوات التي لها أذان وتنبيه
  List<String> get prayers =>
      sunni ? const ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'] : const ['fajr', 'dhuhr', 'maghrib'];

  /// صفوف جدول المواقيت
  List<String> get rows => sunni
      ? const ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha']
      : const ['fajr', 'sunrise', 'dhuhr', 'sunset', 'maghrib', 'midnight'];

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    madhhab = sunniEnabled ? (p.getString('madhhab') ?? 'jafari') : 'jafari';
    method = p.getString('calc_method') ?? 'iraqWaqf';
    hanafiAsr = p.getBool('asr_hanafi') ?? false;
    notifyListeners();
  }

  Future<void> set({String? madhhab, String? method, bool? hanafiAsr}) async {
    final p = await SharedPreferences.getInstance();
    if (madhhab != null) await p.setString('madhhab', this.madhhab = madhhab);
    if (method != null) await p.setString('calc_method', this.method = method);
    if (hanafiAsr != null) await p.setBool('asr_hanafi', this.hanafiAsr = hanafiAsr);
    notifyListeners();
  }

  DayTimes compute(DateTime date, double lat, double lng) {
    if (sunni) {
      return SunniEngine(SunniMethod.byId(method), hanafiAsr: hanafiAsr).compute(date, lat, lng);
    }
    final t = const SistaniEngine().compute(date, lat, lng);
    return DayTimes(
        fajr: t.fajr,
        sunrise: t.sunrise,
        dhuhr: t.dhuhr,
        sunset: t.sunset,
        maghrib: t.maghrib,
        midnight: t.midnight);
  }
}
