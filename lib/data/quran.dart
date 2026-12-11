import 'package:flutter/services.dart' show rootBundle;

/// سورة من القرآن الكريم (من بيانات مشروع Tanzil)
class Sura {
  final int index; // 1..114
  final int ayas;
  final String name; // الاسم العربي
  final String tname; // الاسم بالحروف اللاتينية
  final bool meccan;
  const Sura(this.index, this.ayas, this.name, this.tname, this.meccan);

  /// «سورة الفاتحة»، «سورة البقرة»…
  String get title => 'سورة $name';
}

/// بداية جزء من أجزاء القرآن الثلاثين
class JuzStart {
  final int index, sura, aya;
  const JuzStart(this.index, this.sura, this.aya);
}

/// مقطع متصل من سورة واحدة (يُستخدم لعرض الجزء)
class AyaRange {
  final int sura, from, to;
  const AyaRange(this.sura, this.from, this.to);
}

/// نص القرآن الكريم: Tanzil Quran Text (Uthmani)، يُقرأ من الملف كما هو دون أي تعديل.
/// الملفان في assets/quran/ منسوخان حرفياً من tanzil.net ومعهما نص الحقوق.
class Quran {
  final List<Sura> suras;
  final List<JuzStart> juzs;
  final List<List<String>> _ayat; // _ayat[sura-1][aya-1]
  const Quran(this.suras, this.juzs, this._ayat);

  /// مقاطع الجزء n (1..30) سورةً سورة
  List<AyaRange> juzRanges(int n) {
    final start = juzs[n - 1];
    // نهاية الجزء: الآية التي قبل بداية الجزء التالي
    int endSura = 114, endAya = suras[113].ayas;
    if (n < 30) {
      final next = juzs[n];
      if (next.aya > 1) {
        endSura = next.sura;
        endAya = next.aya - 1;
      } else {
        endSura = next.sura - 1;
        endAya = suras[endSura - 1].ayas;
      }
    }
    return [
      for (var su = start.sura; su <= endSura; su++)
        AyaRange(su, su == start.sura ? start.aya : 1,
            su == endSura ? endAya : suras[su - 1].ayas),
    ];
  }

  /// البسملة كما هي في نص Tanzil (الآية الأولى من الفاتحة)
  String get basmala => _ayat[0][0];

  String aya(int sura, int aya) => _ayat[sura - 1][aya - 1];
  List<String> ayatOf(int sura) => _ayat[sura - 1];

  /// في نص Tanzil تبدأ الآية الأولى من كل سورة (عدا الفاتحة والتوبة) بالبسملة.
  /// للعرض فقط: نُظهر البسملة عنواناً فوق السورة، والنص المخزّن لا يتغيّر.
  /// في سورتي التين والقدر تأتي الباء مشدّدة (بِّسْمِ) في نص Tanzil، فنقارن بلا الشدّة.
  int _basmalaEnd(int sura) {
    if (sura == 1 || sura == 9) return -1;
    final first = _ayat[sura - 1].first;
    final n = basmala.length + (first.startsWith(basmala) ? 0 : 1);
    if (first.length <= n || first[n] != ' ') return -1;
    return first.substring(0, n).replaceAll('\u0651', '') ==
            basmala.replaceAll('\u0651', '')
        ? n
        : -1;
  }

  bool hasBasmalaHeader(int sura) => _basmalaEnd(sura) > 0;

  String displayAya(int sura, int aya) {
    final t = _ayat[sura - 1][aya - 1];
    final end = aya == 1 ? _basmalaEnd(sura) : -1;
    return end > 0 ? t.substring(end + 1) : t;
  }

  static Quran? _cache;

  static Future<Quran> load() async {
    if (_cache != null) return _cache!;
    final text = await rootBundle.loadString('assets/quran/quran-uthmani.txt');
    final meta = await rootBundle.loadString('assets/quran/quran-data.xml');
    return _cache = parse(text, meta);
  }

  static Quran parse(String text, String meta) {
    final re = RegExp(r'<sura index="(\d+)" ayas="(\d+)" start="\d+" name="([^"]+)" tname="([^"]+)"[^>]*type="(\w+)"');
    final suras = [
      for (final m in re.allMatches(meta))
        Sura(int.parse(m[1]!), int.parse(m[2]!), m[3]!, m[4]!.replaceAll('&#39;', "'"),
            m[5] == 'Meccan'),
    ];
    final ayat = [for (final s in suras) List<String>.filled(s.ayas, '')];
    for (final line in text.split('\n')) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final a = line.indexOf('|'), b = line.indexOf('|', a + 1);
      if (a < 0 || b < 0) continue;
      final s = int.parse(line.substring(0, a)), n = int.parse(line.substring(a + 1, b));
      ayat[s - 1][n - 1] = line.substring(b + 1).trimRight();
    }
    final juzRe = RegExp(r'<juz index="(\d+)" sura="(\d+)" aya="(\d+)"');
    final juzs = [
      for (final m in juzRe.allMatches(meta))
        JuzStart(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!)),
    ];
    return Quran(suras, juzs, ayat);
  }

  /// أرقام عربية-هندية لعلامة نهاية الآية
  static String arabicDigits(int n) =>
      n.toString().split('').map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)]).join();
}
