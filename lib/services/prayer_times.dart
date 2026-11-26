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
  final int offsetMinutes; // summer/winter manual adjustment (+60 / -60)

  const City(this.key, this.nameAr, this.lat, this.lng,
      [this.method = 'egypt', this.offsetMinutes = 0]);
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

  /// Searchable cities (Arabic name with country; key holds English search words).
  static const List<City> cities = [
    City('cairo', 'القاهرة، مصر', 30.0444, 31.2357, 'egypt'),
    City('giza', 'الجيزة، مصر', 30.0131, 31.2089, 'egypt'),
    City('alexandria', 'الإسكندرية، مصر', 31.2001, 29.9187, 'egypt'),
    City('benha qalyubia', 'بنها، مصر', 30.4659, 31.1848, 'egypt'),
    City('shubra el kheima', 'شبرا الخيمة، مصر', 30.1286, 31.2422, 'egypt'),
    City('mansoura', 'المنصورة، مصر', 31.0409, 31.3785, 'egypt'),
    City('tanta', 'طنطا، مصر', 30.7865, 31.0004, 'egypt'),
    City('mahalla', 'المحلة الكبرى، مصر', 30.9697, 31.1663, 'egypt'),
    City('zagazig', 'الزقازيق، مصر', 30.5877, 31.502, 'egypt'),
    City('shebin el kom', 'شبين الكوم، مصر', 30.5586, 31.0101, 'egypt'),
    City('kafr el sheikh', 'كفر الشيخ، مصر', 31.1107, 30.9388, 'egypt'),
    City('damanhour', 'دمنهور، مصر', 31.0341, 30.4682, 'egypt'),
    City('damietta', 'دمياط، مصر', 31.4165, 31.8133, 'egypt'),
    City('port said', 'بورسعيد، مصر', 31.2653, 32.3019, 'egypt'),
    City('ismailia', 'الإسماعيلية، مصر', 30.5965, 32.2715, 'egypt'),
    City('suez', 'السويس، مصر', 29.9668, 32.5498, 'egypt'),
    City('fayoum', 'الفيوم، مصر', 29.3084, 30.8428, 'egypt'),
    City('beni suef', 'بني سويف، مصر', 29.0661, 31.0994, 'egypt'),
    City('minya', 'المنيا، مصر', 28.0871, 30.7618, 'egypt'),
    City('assiut', 'أسيوط، مصر', 27.1783, 31.1859, 'egypt'),
    City('sohag', 'سوهاج، مصر', 26.5591, 31.6957, 'egypt'),
    City('qena', 'قنا، مصر', 26.1551, 32.716, 'egypt'),
    City('luxor', 'الأقصر، مصر', 25.6872, 32.6396, 'egypt'),
    City('aswan', 'أسوان، مصر', 24.0889, 32.8998, 'egypt'),
    City('hurghada red sea', 'الغردقة، مصر', 27.2579, 33.8116, 'egypt'),
    City('sharm el sheikh', 'شرم الشيخ، مصر', 27.9158, 34.33, 'egypt'),
    City('el tor south sinai', 'الطور، مصر', 28.2417, 33.6222, 'egypt'),
    City('arish', 'العريش، مصر', 31.1316, 33.7984, 'egypt'),
    City('marsa matrouh', 'مرسى مطروح، مصر', 31.3543, 27.2373, 'egypt'),
    City('kharga new valley', 'الخارجة، مصر', 25.439, 30.5586, 'egypt'),
    City('6th october', 'السادس من أكتوبر، مصر', 29.9285, 30.9188, 'egypt'),
    City('new cairo', 'القاهرة الجديدة، مصر', 30.03, 31.47, 'egypt'),
    City('10th of ramadan', 'العاشر من رمضان، مصر', 30.293, 31.742, 'egypt'),
    City('siwa', 'سيوة، مصر', 29.2032, 25.5195, 'egypt'),
    City('makkah mecca', 'مكة المكرمة، السعودية', 21.4225, 39.8262, 'makkah'),
    City('madinah medina', 'المدينة المنورة، السعودية', 24.4672, 39.6111, 'makkah'),
    City('riyadh', 'الرياض، السعودية', 24.7136, 46.6753, 'makkah'),
    City('jeddah', 'جدة، السعودية', 21.4858, 39.1925, 'makkah'),
    City('dammam', 'الدمام، السعودية', 26.4207, 50.0888, 'makkah'),
    City('taif', 'الطائف، السعودية', 21.2854, 40.4183, 'makkah'),
    City('tabuk', 'تبوك، السعودية', 28.3835, 36.5662, 'makkah'),
    City('abha', 'أبها، السعودية', 18.2465, 42.5117, 'makkah'),
    City('buraydah qassim', 'بريدة، السعودية', 26.3592, 43.9818, 'makkah'),
    City('hail', 'حائل، السعودية', 27.5114, 41.7208, 'makkah'),
    City('jazan', 'جازان، السعودية', 16.8892, 42.5511, 'makkah'),
    City('khobar', 'الخبر، السعودية', 26.2172, 50.1971, 'makkah'),
    City('dubai', 'دبي، الإمارات', 25.2048, 55.2708, 'mwl'),
    City('abu dhabi', 'أبوظبي، الإمارات', 24.4539, 54.3773, 'mwl'),
    City('sharjah', 'الشارقة، الإمارات', 25.3463, 55.4209, 'mwl'),
    City('al ain', 'العين، الإمارات', 24.2075, 55.7447, 'mwl'),
    City('kuwait', 'الكويت، الكويت', 29.3759, 47.9774, 'mwl'),
    City('doha', 'الدوحة، قطر', 25.2854, 51.531, 'mwl'),
    City('manama', 'المنامة، البحرين', 26.2235, 50.5876, 'mwl'),
    City('muscat', 'مسقط، عُمان', 23.588, 58.3829, 'mwl'),
    City('salalah', 'صلالة، عُمان', 17.0151, 54.0924, 'mwl'),
    City('sanaa', 'صنعاء، اليمن', 15.3694, 44.191, 'makkah'),
    City('aden', 'عدن، اليمن', 12.7855, 45.0187, 'makkah'),
    City('amman', 'عمّان، الأردن', 31.9454, 35.9284, 'mwl'),
    City('irbid', 'إربد، الأردن', 32.5556, 35.85, 'mwl'),
    City('aqaba', 'العقبة، الأردن', 29.5321, 35.0063, 'mwl'),
    City('jerusalem al quds', 'القدس، فلسطين', 31.7683, 35.2137, 'mwl'),
    City('gaza', 'غزة، فلسطين', 31.5017, 34.4668, 'mwl'),
    City('ramallah', 'رام الله، فلسطين', 31.9038, 35.2034, 'mwl'),
    City('nablus', 'نابلس، فلسطين', 32.2211, 35.2544, 'mwl'),
    City('hebron khalil', 'الخليل، فلسطين', 31.5326, 35.0998, 'mwl'),
    City('damascus', 'دمشق، سوريا', 33.5138, 36.2765, 'mwl'),
    City('aleppo', 'حلب، سوريا', 36.2021, 37.1343, 'mwl'),
    City('homs', 'حمص، سوريا', 34.7324, 36.7137, 'mwl'),
    City('beirut', 'بيروت، لبنان', 33.8938, 35.5018, 'mwl'),
    City('tripoli lebanon', 'طرابلس، لبنان', 34.4367, 35.8497, 'mwl'),
    City('baghdad', 'بغداد، العراق', 33.3152, 44.3661, 'mwl'),
    City('basra', 'البصرة، العراق', 30.5085, 47.7804, 'mwl'),
    City('mosul', 'الموصل، العراق', 36.3489, 43.1577, 'mwl'),
    City('erbil', 'أربيل، العراق', 36.1911, 44.0092, 'mwl'),
    City('najaf', 'النجف، العراق', 32.0259, 44.3462, 'mwl'),
    City('khartoum', 'الخرطوم، السودان', 15.5007, 32.5599, 'egypt'),
    City('omdurman', 'أم درمان، السودان', 15.6445, 32.4777, 'egypt'),
    City('port sudan', 'بورتسودان، السودان', 19.6158, 37.2164, 'egypt'),
    City('tripoli libya', 'طرابلس، ليبيا', 32.8872, 13.1913, 'egypt'),
    City('benghazi', 'بنغازي، ليبيا', 32.1167, 20.0667, 'egypt'),
    City('misrata', 'مصراتة، ليبيا', 32.3754, 15.0925, 'egypt'),
    City('tunis', 'تونس، تونس', 36.8065, 10.1815, 'mwl'),
    City('sfax', 'صفاقس، تونس', 34.7406, 10.7603, 'mwl'),
    City('sousse', 'سوسة، تونس', 35.8256, 10.6084, 'mwl'),
    City('algiers', 'الجزائر، الجزائر', 36.7538, 3.0588, 'mwl'),
    City('oran', 'وهران، الجزائر', 35.6971, -0.6308, 'mwl'),
    City('constantine', 'قسنطينة، الجزائر', 36.365, 6.6147, 'mwl'),
    City('rabat', 'الرباط، المغرب', 34.0209, -6.8416, 'mwl'),
    City('casablanca', 'الدار البيضاء، المغرب', 33.5731, -7.5898, 'mwl'),
    City('marrakesh', 'مراكش، المغرب', 31.6295, -7.9811, 'mwl'),
    City('fes', 'فاس، المغرب', 34.0181, -5.0078, 'mwl'),
    City('tangier', 'طنجة، المغرب', 35.7595, -5.834, 'mwl'),
    City('agadir', 'أكادير، المغرب', 30.4278, -9.5981, 'mwl'),
    City('nouakchott', 'نواكشوط، موريتانيا', 18.0735, -15.9582, 'mwl'),
    City('mogadishu', 'مقديشو، الصومال', 2.0469, 45.3182, 'mwl'),
    City('djibouti', 'جيبوتي، جيبوتي', 11.5721, 43.1456, 'mwl'),
    City('addis ababa', 'أديس أبابا، إثيوبيا', 8.9806, 38.7578, 'mwl'),
    City('nairobi', 'نيروبي، كينيا', -1.2921, 36.8219, 'mwl'),
    City('dar es salaam', 'دار السلام، تنزانيا', -6.7924, 39.2083, 'mwl'),
    City('lagos', 'لاغوس، نيجيريا', 6.5244, 3.3792, 'mwl'),
    City('kano', 'كانو، نيجيريا', 12.0022, 8.592, 'mwl'),
    City('abuja', 'أبوجا، نيجيريا', 9.0765, 7.3986, 'mwl'),
    City('dakar', 'داكار، السنغال', 14.7167, -17.4677, 'mwl'),
    City('bamako', 'باماكو، مالي', 12.6392, -8.0029, 'mwl'),
    City('niamey', 'نيامي، النيجر', 13.5116, 2.1254, 'mwl'),
    City('ndjamena', 'انجامينا، تشاد', 12.1348, 15.0557, 'mwl'),
    City('accra', 'أكرا، غانا', 5.6037, -0.187, 'mwl'),
    City('johannesburg', 'جوهانسبرغ، جنوب أفريقيا', -26.2041, 28.0473, 'mwl'),
    City('cape town', 'كيب تاون، جنوب أفريقيا', -33.9249, 18.4241, 'mwl'),
    City('istanbul', 'إسطنبول، تركيا', 41.0082, 28.9784, 'mwl'),
    City('ankara', 'أنقرة، تركيا', 39.9334, 32.8597, 'mwl'),
    City('izmir', 'إزمير، تركيا', 38.4237, 27.1428, 'mwl'),
    City('bursa', 'بورصة، تركيا', 40.1885, 29.061, 'mwl'),
    City('konya', 'قونية، تركيا', 37.8746, 32.4932, 'mwl'),
    City('antalya', 'أنطاليا، تركيا', 36.8969, 30.7133, 'mwl'),
    City('tehran', 'طهران، إيران', 35.6892, 51.389, 'mwl'),
    City('mashhad', 'مشهد، إيران', 36.2605, 59.6168, 'mwl'),
    City('karachi', 'كراتشي، باكستان', 24.8607, 67.0011, 'mwl'),
    City('lahore', 'لاهور، باكستان', 31.5204, 74.3587, 'mwl'),
    City('islamabad', 'إسلام آباد، باكستان', 33.6844, 73.0479, 'mwl'),
    City('peshawar', 'بيشاور، باكستان', 34.0151, 71.5249, 'mwl'),
    City('kabul', 'كابول، أفغانستان', 34.5553, 69.2075, 'mwl'),
    City('delhi', 'دلهي، الهند', 28.6139, 77.209, 'mwl'),
    City('mumbai', 'مومباي، الهند', 19.076, 72.8777, 'mwl'),
    City('hyderabad india', 'حيدر آباد، الهند', 17.385, 78.4867, 'mwl'),
    City('kolkata', 'كولكاتا، الهند', 22.5726, 88.3639, 'mwl'),
    City('dhaka', 'دكا، بنغلاديش', 23.8103, 90.4125, 'mwl'),
    City('chittagong', 'شيتاغونغ، بنغلاديش', 22.3569, 91.7832, 'mwl'),
    City('colombo', 'كولومبو، سريلانكا', 6.9271, 79.8612, 'mwl'),
    City('male maldives', 'ماليه، المالديف', 4.1755, 73.5093, 'mwl'),
    City('tashkent', 'طشقند، أوزبكستان', 41.2995, 69.2401, 'mwl'),
    City('samarkand', 'سمرقند، أوزبكستان', 39.627, 66.975, 'mwl'),
    City('almaty', 'ألماتي، كازاخستان', 43.222, 76.8512, 'mwl'),
    City('baku', 'باكو، أذربيجان', 40.4093, 49.8671, 'mwl'),
    City('bishkek', 'بيشكيك، قيرغيزستان', 42.8746, 74.5698, 'mwl'),
    City('dushanbe', 'دوشنبه، طاجيكستان', 38.5598, 68.787, 'mwl'),
    City('jakarta', 'جاكرتا، إندونيسيا', -6.2088, 106.8456, 'mwl'),
    City('surabaya', 'سورابايا، إندونيسيا', -7.2575, 112.7521, 'mwl'),
    City('bandung', 'باندونغ، إندونيسيا', -6.9175, 107.6191, 'mwl'),
    City('medan', 'ميدان، إندونيسيا', 3.5952, 98.6722, 'mwl'),
    City('kuala lumpur', 'كوالالمبور، ماليزيا', 3.139, 101.6869, 'mwl'),
    City('penang', 'بينانغ، ماليزيا', 5.4141, 100.3288, 'mwl'),
    City('singapore', 'سنغافورة، سنغافورة', 1.3521, 103.8198, 'mwl'),
    City('bangkok', 'بانكوك، تايلاند', 13.7563, 100.5018, 'mwl'),
    City('manila', 'مانيلا، الفلبين', 14.5995, 120.9842, 'mwl'),
    City('beijing', 'بكين، الصين', 39.9042, 116.4074, 'mwl'),
    City('shanghai', 'شنغهاي، الصين', 31.2304, 121.4737, 'mwl'),
    City('guangzhou', 'قوانغتشو، الصين', 23.1291, 113.2644, 'mwl'),
    City('urumqi', 'أورومتشي، الصين', 43.8256, 87.6168, 'mwl'),
    City('hong kong', 'هونغ كونغ، الصين', 22.3193, 114.1694, 'mwl'),
    City('tokyo', 'طوكيو، اليابان', 35.6762, 139.6503, 'mwl'),
    City('seoul', 'سيول، كوريا الجنوبية', 37.5665, 126.978, 'mwl'),
    City('london', 'لندن، بريطانيا', 51.5074, -0.1278, 'mwl'),
    City('birmingham', 'برمنغهام، بريطانيا', 52.4862, -1.8904, 'mwl'),
    City('manchester', 'مانشستر، بريطانيا', 53.4808, -2.2426, 'mwl'),
    City('glasgow', 'غلاسكو، بريطانيا', 55.8642, -4.2518, 'mwl'),
    City('dublin', 'دبلن، أيرلندا', 53.3498, -6.2603, 'mwl'),
    City('paris', 'باريس، فرنسا', 48.8566, 2.3522, 'mwl'),
    City('marseille', 'مرسيليا، فرنسا', 43.2965, 5.3698, 'mwl'),
    City('lyon', 'ليون، فرنسا', 45.764, 4.8357, 'mwl'),
    City('berlin', 'برلين، ألمانيا', 52.52, 13.405, 'mwl'),
    City('munich', 'ميونخ، ألمانيا', 48.1351, 11.582, 'mwl'),
    City('frankfurt', 'فرانكفورت، ألمانيا', 50.1109, 8.6821, 'mwl'),
    City('hamburg', 'هامبورغ، ألمانيا', 53.5511, 9.9937, 'mwl'),
    City('cologne', 'كولونيا، ألمانيا', 50.9375, 6.9603, 'mwl'),
    City('amsterdam', 'أمستردام، هولندا', 52.3676, 4.9041, 'mwl'),
    City('rotterdam', 'روتردام، هولندا', 51.9244, 4.4777, 'mwl'),
    City('brussels', 'بروكسل، بلجيكا', 50.8503, 4.3517, 'mwl'),
    City('vienna', 'فيينا، النمسا', 48.2082, 16.3738, 'mwl'),
    City('zurich', 'زيورخ، سويسرا', 47.3769, 8.5417, 'mwl'),
    City('geneva', 'جنيف، سويسرا', 46.2044, 6.1432, 'mwl'),
    City('rome', 'روما، إيطاليا', 41.9028, 12.4964, 'mwl'),
    City('milan', 'ميلانو، إيطاليا', 45.4642, 9.19, 'mwl'),
    City('madrid', 'مدريد، إسبانيا', 40.4168, -3.7038, 'mwl'),
    City('barcelona', 'برشلونة، إسبانيا', 41.3851, 2.1734, 'mwl'),
    City('lisbon', 'لشبونة، البرتغال', 38.7223, -9.1393, 'mwl'),
    City('athens', 'أثينا، اليونان', 37.9838, 23.7275, 'mwl'),
    City('stockholm', 'ستوكهولم، السويد', 59.3293, 18.0686, 'mwl'),
    City('oslo', 'أوسلو، النرويج', 59.9139, 10.7522, 'mwl'),
    City('copenhagen', 'كوبنهاغن، الدنمارك', 55.6761, 12.5683, 'mwl'),
    City('helsinki', 'هلسنكي، فنلندا', 60.1699, 24.9384, 'mwl'),
    City('warsaw', 'وارسو، بولندا', 52.2297, 21.0122, 'mwl'),
    City('sarajevo', 'سراييفو، البوسنة', 43.8563, 18.4131, 'mwl'),
    City('tirana', 'تيرانا، ألبانيا', 41.3275, 19.8187, 'mwl'),
    City('pristina', 'بريشتينا، كوسوفو', 42.6629, 21.1655, 'mwl'),
    City('moscow', 'موسكو، روسيا', 55.7558, 37.6173, 'mwl'),
    City('kazan', 'قازان، روسيا', 55.7887, 49.1221, 'mwl'),
    City('grozny', 'غروزني، روسيا', 43.3178, 45.6949, 'mwl'),
    City('new york', 'نيويورك، أمريكا', 40.7128, -74.006, 'mwl'),
    City('washington', 'واشنطن، أمريكا', 38.9072, -77.0369, 'mwl'),
    City('chicago', 'شيكاغو، أمريكا', 41.8781, -87.6298, 'mwl'),
    City('los angeles', 'لوس أنجلوس، أمريكا', 34.0522, -118.2437, 'mwl'),
    City('houston', 'هيوستن، أمريكا', 29.7604, -95.3698, 'mwl'),
    City('dallas', 'دالاس، أمريكا', 32.7767, -96.797, 'mwl'),
    City('detroit dearborn', 'ديترويت، أمريكا', 42.3314, -83.0458, 'mwl'),
    City('san francisco', 'سان فرانسيسكو، أمريكا', 37.7749, -122.4194, 'mwl'),
    City('miami', 'ميامي، أمريكا', 25.7617, -80.1918, 'mwl'),
    City('toronto', 'تورونتو، كندا', 43.6532, -79.3832, 'mwl'),
    City('montreal', 'مونتريال، كندا', 45.5017, -73.5673, 'mwl'),
    City('vancouver', 'فانكوفر، كندا', 49.2827, -123.1207, 'mwl'),
    City('ottawa', 'أوتاوا، كندا', 45.4215, -75.6972, 'mwl'),
    City('mexico city', 'مكسيكو، المكسيك', 19.4326, -99.1332, 'mwl'),
    City('sao paulo', 'ساو باولو، البرازيل', -23.5505, -46.6333, 'mwl'),
    City('buenos aires', 'بوينس آيرس، الأرجنتين', -34.6037, -58.3816, 'mwl'),
    City('sydney', 'سيدني، أستراليا', -33.8688, 151.2093, 'mwl'),
    City('melbourne', 'ملبورن، أستراليا', -37.8136, 144.9631, 'mwl'),
    City('auckland', 'أوكلاند، نيوزيلندا', -36.8485, 174.7633, 'mwl'),
  ];

  static const Map<String, String> _legacyKeys = {
    'qalyubia': 'benha qalyubia', 'shebin': 'shebin el kom',
    'kafrelsheikh': 'kafr el sheikh', 'portsaid': 'port said', 'benisuef': 'beni suef',
    'hurghada': 'hurghada red sea', 'sharm': 'sharm el sheikh', 'matrouh': 'marsa matrouh',
    'makkah': 'makkah mecca', 'madinah': 'madinah medina',
  };

  static City cityByKey(String key) {
    final k = _legacyKeys[key] ?? key;
    return cities.firstWhere((c) => c.key == k, orElse: () => cities.first);
  }

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي');

  /// Search by Arabic or English city / country name.
  static List<City> search(String query) {
    final q = _norm(query.trim());
    if (q.isEmpty) return cities;
    return cities
        .where((c) => _norm(c.nameAr).contains(q) || c.key.contains(q))
        .toList();
  }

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
      dt = dt.add(Duration(minutes: extraMinutes + city.offsetMinutes));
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

  /// Picks a sensible calculation method for GPS coordinates.
  static String methodForCoords(double lat, double lng) {
    // Egypt & Sudan
    if (lat > 8 && lat < 32.5 && lng > 21.5 && lng < 37.5) return 'egypt';
    // Arabian Peninsula (Umm al-Qura)
    if (lat > 12 && lat < 32.5 && lng > 34.5 && lng < 60) return 'makkah';
    return 'mwl';
  }

  // ---------- Qibla ----------
  static const double kaabaLat = 21.422487;
  static const double kaabaLng = 39.826206;

  /// Bearing to the Kaaba in degrees from TRUE north (great-circle).
  static double qiblaBearing(double lat, double lng) {
    final p1 = lat * _d2r;
    final k1 = kaabaLat * _d2r;
    final dl = (kaabaLng - lng) * _d2r;
    final b = math.atan2(
      math.sin(dl),
      math.cos(p1) * math.tan(k1) - math.sin(p1) * math.cos(dl),
    );
    return (b / _d2r + 360) % 360;
  }

  /// Distance to the Kaaba in km (haversine).
  static double distanceToKaabaKm(double lat, double lng) {
    final dLat = (kaabaLat - lat) * _d2r;
    final dLng = (kaabaLng - lng) * _d2r;
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat * _d2r) *
            math.cos(kaabaLat * _d2r) *
            math.pow(math.sin(dLng / 2), 2);
    return 6371 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static String formatTime(DateTime t) {
    final h24 = t.hour;
    final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
    final m = t.minute.toString().padLeft(2, '0');
    final suffix = h24 < 12 ? 'ص' : 'م';
    return '$h12:$m $suffix';
  }
}
