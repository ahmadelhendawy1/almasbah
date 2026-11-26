/// Prayer Times Calculator
/// Offline astronomical calculation (PrayTimes algorithm).
/// Default: Egyptian General Authority of Survey (Fajr 19.5°, Isha 17.5°, Asr Shafi'i).
library;

import 'dart:math' as math;

class City {
  final String key;
  final String nameAr;
  final double lat;
  final double lng;
  final String method; // 'egypt' | 'makkah' | 'mwl'

  const City(this.key, this.nameAr, this.lat, this.lng, [this.method = 'egypt']);
}

class PrayerMethod {
  final String key;
  final String nameAr;
  final double fajrAngle;
  final double ishaAngle; // used when ishaMinutes == null
  final int? ishaMinutes; // minutes after maghrib (Umm al-Qura)

  const PrayerMethod(this.key, this.nameAr, this.fajrAngle, this.ishaAngle,
      [this.ishaMinutes]);
}

class DayPrayerTimes {
  final DateTime date; // local date (midnight)
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  const DayPrayerTimes({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  /// The five prayers (without sunrise), in order.
  List<DateTime> get fivePrayers => [fajr, dhuhr, asr, maghrib, isha];

  /// All six times including sunrise, in order.
  List<DateTime> get allTimes => [fajr, sunrise, dhuhr, asr, maghrib, isha];
}

class PrayerTimesCalculator {
  static const List<String> prayerNamesAr = [
    'الفجر',
    'الشروق',
    'الظهر',
    'العصر',
    'المغرب',
    'العشاء',
  ];

  static const List<String> fivePrayerNamesAr = [
    'الفجر',
    'الظهر',
    'العصر',
    'المغرب',
    'العشاء',
  ];

  static const Map<String, PrayerMethod> methods = {
    'egypt': PrayerMethod('egypt', 'الهيئة المصرية العامة للمساحة', 19.5, 17.5),
    'makkah': PrayerMethod('makkah', 'أم القرى - مكة المكرمة', 18.5, 0, 90),
    'mwl': PrayerMethod('mwl', 'رابطة العالم الإسلامي', 18.0, 17.0),
  };

  static const List<City> cities = [
    City('cairo', 'القاهرة', 30.0444, 31.2357),
    City('giza', 'الجيزة', 30.0131, 31.2089),
    City('alexandria', 'الإسكندرية', 31.2001, 29.9187),
    City('qalyubia', 'بنها', 30.4659, 31.1848),
    City('mansoura', 'المنصورة', 31.0409, 31.3785),
    City('tanta', 'طنطا', 30.7865, 31.0004),
    City('zagazig', 'الزقازيق', 30.5877, 31.5020),
    City('shebin', 'شبين الكوم', 30.5586, 31.0101),
    City('kafrelsheikh', 'كفر الشيخ', 31.1107, 30.9388),
    City('damanhour', 'دمنهور', 31.0341, 30.4682),
    City('damietta', 'دمياط', 31.4165, 31.8133),
    City('portsaid', 'بورسعيد', 31.2653, 32.3019),
    City('ismailia', 'الإسماعيلية', 30.5965, 32.2715),
    City('suez', 'السويس', 29.9668, 32.5498),
    City('fayoum', 'الفيوم', 29.3084, 30.8428),
    City('benisuef', 'بني سويف', 29.0661, 31.0994),
    City('minya', 'المنيا', 28.0871, 30.7618),
    City('assiut', 'أسيوط', 27.1783, 31.1859),
    City('sohag', 'سوهاج', 26.5591, 31.6957),
    City('qena', 'قنا', 26.1551, 32.7160),
    City('luxor', 'الأقصر', 25.6872, 32.6396),
    City('aswan', 'أسوان', 24.0889, 32.8998),
    City('hurghada', 'الغردقة', 27.2579, 33.8116),
    City('sharm', 'شرم الشيخ', 27.9158, 34.3300),
    City('arish', 'العريش', 31.1316, 33.7984),
    City('matrouh', 'مرسى مطروح', 31.3543, 27.2373),
    City('makkah', 'مكة المكرمة', 21.4225, 39.8262, 'makkah'),
    City('madinah', 'المدينة المنورة', 24.4672, 39.6111, 'makkah'),
    City('riyadh', 'الرياض', 24.7136, 46.6753, 'makkah'),
    City('jeddah', 'جدة', 21.4858, 39.1925, 'makkah'),
    City('dubai', 'دبي', 25.2048, 55.2708, 'mwl'),
    City('kuwait', 'الكويت', 29.3759, 47.9774, 'mwl'),
    City('doha', 'الدوحة', 25.2854, 51.5310, 'mwl'),
    City('amman', 'عمّان', 31.9454, 35.9284, 'mwl'),
    City('khartoum', 'الخرطوم', 15.5007, 32.5599, 'egypt'),
  ];

  static City cityByKey(String key) =>
      cities.firstWhere((c) => c.key == key, orElse: () => cities.first);

  // ---------- math helpers ----------
  static const double _d2r = math.pi / 180.0;
  static double _sin(double d) => math.sin(d * _d2r);
  static double _cos(double d) => math.cos(d * _d2r);
  static double _tan(double d) => math.tan(d * _d2r);
  static double _asin(double x) => math.asin(x) / _d2r;
  static double _acos(double x) => math.acos(x.clamp(-1.0, 1.0)) / _d2r;
  static double _atan2(double y, double x) => math.atan2(y, x) / _d2r;
  static double _acot(double x) => math.atan(1 / x) / _d2r;
  static double _fix(double a, double b) {
    final r = a - b * (a / b).floorToDouble();
    return r < 0 ? r + b : r;
  }

  static double _julian(int year, int month, int day) {
    var y = year;
    var m = month;
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floorToDouble();
    final b = 2 - a + (a / 4).floorToDouble();
    return (365.25 * (y + 4716)).floorToDouble() +
        (30.6001 * (m + 1)).floorToDouble() +
        day +
        b -
        1524.5;
  }

  /// returns [declination, equationOfTime]
  static List<double> _sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fix(357.529 + 0.98560028 * d, 360);
    final q = _fix(280.459 + 0.98564736 * d, 360);
    final l = _fix(q + 1.915 * _sin(g) + 0.020 * _sin(2 * g), 360);
    final e = 23.439 - 0.00000036 * d;
    final ra = _fix(_atan2(_cos(e) * _sin(l), _cos(l)) / 15, 24);
    final eqt = q / 15 - ra;
    final decl = _asin(_sin(e) * _sin(l));
    return [decl, eqt];
  }

  /// Calculate prayer times for a local calendar date.
  static DayPrayerTimes calculate(DateTime localDate, City city) {
    final method = methods[city.method] ?? methods['egypt']!;
    final lat = city.lat;
    final lng = city.lng;
    final jd = _julian(localDate.year, localDate.month, localDate.day) -
        lng / (15 * 24);

    double midDay(double t) => _fix(12 - _sunPosition(jd + t)[1], 24);

    double sunAngleTime(double angle, double t, {bool ccw = false}) {
      final decl = _sunPosition(jd + t)[0];
      final noon = midDay(t);
      final tt = _acos((-_sin(angle) - _sin(decl) * _sin(lat)) /
              (_cos(decl) * _cos(lat))) /
          15;
      return noon + (ccw ? -tt : tt);
    }

    double asrTime(double factor, double t) {
      final decl = _sunPosition(jd + t)[0];
      final angle = -_acot(factor + _tan((lat - decl).abs()));
      return sunAngleTime(angle, t);
    }

    var h = <double>[5, 6, 12, 13, 18, 18];
    for (var i = 0; i < 2; i++) {
      final p = h.map((x) => x / 24).toList();
      final fajr = sunAngleTime(method.fajrAngle, p[0], ccw: true);
      final sunrise = sunAngleTime(0.833, p[1], ccw: true);
      final dhuhr = midDay(p[2]);
      final asr = asrTime(1, p[3]);
      final sunset = sunAngleTime(0.833, p[4]);
      final isha = method.ishaMinutes != null
          ? sunset + method.ishaMinutes! / 60.0
          : sunAngleTime(method.ishaAngle, p[5]);
      h = [fajr, sunrise, dhuhr, asr, sunset, isha];
    }

    // Convert to UTC hours, then to local DateTime (device timezone incl. DST)
    final base = DateTime.utc(localDate.year, localDate.month, localDate.day);
    DateTime toLocal(double hoursLocalSolar, {int extraMinutes = 0}) {
      final utcHours = hoursLocalSolar - lng / 15;
      // round up to the next minute (like official tables)
      final totalSeconds = (utcHours * 3600).round();
      var dt = base.add(Duration(seconds: totalSeconds));
      if (dt.second > 0) {
        dt = dt.add(Duration(seconds: 60 - dt.second));
      }
      dt = dt.add(Duration(minutes: extraMinutes));
      return dt.toLocal();
    }

    return DayPrayerTimes(
      date: DateTime(localDate.year, localDate.month, localDate.day),
      fajr: toLocal(h[0]),
      sunrise: toLocal(h[1]),
      dhuhr: toLocal(h[2]),
      asr: toLocal(h[3]),
      maghrib: toLocal(h[4]),
      isha: toLocal(h[5]),
    );
  }

  /// Times for [days] consecutive days starting today.
  static List<DayPrayerTimes> forDays(City city, int days) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(
      days,
      (i) => calculate(today.add(Duration(days: i)), city),
    );
  }

  /// Returns index (0..4 of five prayers) and time of the next prayer.
  static MapEntry<int, DateTime> nextPrayer(City city) {
    final now = DateTime.now();
    for (final day in forDays(city, 2)) {
      final five = day.fivePrayers;
      for (var i = 0; i < five.length; i++) {
        if (five[i].isAfter(now)) return MapEntry(i, five[i]);
      }
    }
    final tomorrow = forDays(city, 2)[1];
    return MapEntry(0, tomorrow.fajr);
  }

  static String formatTime(DateTime t) {
    final h24 = t.hour;
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    final m = t.minute.toString().padLeft(2, '0');
    final suffix = h24 < 12 ? 'ص' : 'م';
    return '$h12:$m $suffix';
  }
}
