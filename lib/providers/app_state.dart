/// App State Provider
/// Manages counts, settings, custom azkar, reminders, prayer times and
/// keeps the Android home-screen widgets in sync.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';

import '../data/azkar_data.dart';
import '../services/adhan_service.dart';
import '../services/native_bridge.dart';
import '../services/notification_service.dart';
import '../services/prayer_times.dart';
import '../theme/app_themes.dart';

class AppState extends ChangeNotifier {
  // ---------------------------------------------------------------- state
  int _currentZikrId = 1;
  Map<int, int> _counts = {};
  Map<int, int> _customTargets = {};
  List<Zikr> _customAzkar = [];
  String _activeCategory = 'tasbih';
  bool _isCompleted = false;

  // settings
  AppTheme _currentTheme = AppTheme.neon;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  String _currentLocale = 'ar';

  // reminders
  bool _morningNotification = true;
  bool _eveningNotification = true;
  bool _sleepNotification = false;
  bool _dailyNotification = false;
  int _morningMinutes = 6 * 60 + 30; // minutes from midnight
  int _eveningMinutes = 17 * 60;
  int _sleepMinutes = 22 * 60 + 30;

  // salawat voice reminder
  bool _salawatEnabled = true;
  int _salawatInterval = 60;
  int _salawatStart = 8;
  int _salawatEnd = 23;
  String _salawatVoice = 'salawat_1';
  bool _salawatRespectSilent = false;

  // adhan
  bool _adhanEnabled = false;
  String _adhanId = 'makkah_mulla';
  String _fajrAdhanId = 'same'; // same | <id>
  List<bool> _adhanPrayers = [true, true, true, true, true];
  bool _adhanVolumeStop = true;
  bool _adhanFlipStop = true;

  // hijri
  int _hijriAdjust = 0;

  // prayer
  String _cityKey = 'cairo';
  double? _gpsLat;
  double? _gpsLng;
  String? _gpsName; // e.g. الإسكندرية
  String _methodOverride = 'auto'; // auto | egypt | makkah | mwl
  int _timeOffset = 0; // minutes: 0 auto (phone), +60 / -60 manual summer/winter
  bool _prayerAtTime = true;
  int _prayerBefore = 0; // minutes, 0 = off
  String _preSound = 'recorded'; // recorded | voice | chime_1..4 | notification
  bool _fajrHaram = true; // Fajr alert = «الصلاة خير من النوم» from Makkah
  bool _qiyam = false; // Qiyam al-Layl alarm (last third of the night)
  bool _afterPrayerAzkar = true;

  /// Navigation request for HomeScreen (0 counter, 1 library, 2 mushaf, 3 prayer, 4 settings)
  int? _requestedTab;

  final AudioPlayer _tickPlayer = AudioPlayer();
  final AudioPlayer _finishPlayer = AudioPlayer();
  final AudioPlayer _previewPlayer = AudioPlayer();
  Timer? _widgetDebounce;
  StreamSubscription<String>? _tapSub;

  // ---------------------------------------------------------------- getters
  int get currentZikrId => _currentZikrId;
  Map<int, int> get counts => _counts;
  Map<int, int> get customTargets => _customTargets;
  List<Zikr> get customAzkar => _customAzkar;
  String get activeCategory => _activeCategory;
  AppTheme get currentTheme => _currentTheme;
  bool get soundEnabled => _soundEnabled;
  bool get vibrationEnabled => _vibrationEnabled;
  bool get isCompleted => _isCompleted;
  String get currentLocale => _currentLocale;

  bool get morningNotification => _morningNotification;
  bool get eveningNotification => _eveningNotification;
  bool get sleepNotification => _sleepNotification;
  bool get dailyNotification => _dailyNotification;
  int get morningMinutes => _morningMinutes;
  int get eveningMinutes => _eveningMinutes;
  int get sleepMinutes => _sleepMinutes;

  bool get salawatEnabled => _salawatEnabled;
  int get salawatInterval => _salawatInterval;
  int get salawatStart => _salawatStart;
  int get salawatEnd => _salawatEnd;
  String get salawatVoice => _salawatVoice;
  bool get salawatRespectSilent => _salawatRespectSilent;
  bool get adhanEnabled => _adhanEnabled;
  String get adhanId => _adhanId;
  String get fajrAdhanId => _fajrAdhanId;
  List<bool> get adhanPrayers => List.unmodifiable(_adhanPrayers);
  bool get adhanVolumeStop => _adhanVolumeStop;
  bool get adhanFlipStop => _adhanFlipStop;
  int get hijriAdjust => _hijriAdjust;

  String get cityKey => _cityKey;
  String get methodOverride => _methodOverride;
  int get timeOffset => _timeOffset;
  bool get hasGps => _gpsLat != null && _gpsLng != null;
  double? get gpsLat => _gpsLat;
  double? get gpsLng => _gpsLng;

  /// Effective location: a listed city or the GPS position, with the chosen
  /// calculation method and summer/winter adjustment applied.
  City get city {
    final City base = (_cityKey == 'gps' && hasGps)
        ? City('gps', '${_gpsName ?? 'موقعي الحالي'} (تلقائي)', _gpsLat!, _gpsLng!,
            PrayerTimesCalculator.methodForCoords(_gpsLat!, _gpsLng!))
        : PrayerTimesCalculator.cityByKey(_cityKey);
    final method = _methodOverride == 'auto' ? base.method : _methodOverride;
    return City(base.key, base.nameAr, base.lat, base.lng, method, _timeOffset);
  }
  bool get prayerAtTime => _prayerAtTime;
  int get prayerBefore => _prayerBefore;
  String get preSound => _preSound;
  bool get fajrHaram => _fajrHaram;
  bool get qiyam => _qiyam;
  bool get afterPrayerAzkar => _afterPrayerAzkar;

  bool get exactAlarmsAllowed => NotificationService().exactAllowed;

  int? takeRequestedTab() {
    final t = _requestedTab;
    _requestedTab = null;
    return t;
  }

  Zikr? findZikr(int id) {
    for (final z in _customAzkar) {
      if (z.id == id) return z;
    }
    return AzkarDatabase.getZikrById(id);
  }

  Zikr? get currentZikr => findZikr(_currentZikrId);

  int get currentCount => _counts[_currentZikrId] ?? 0;

  int countOf(int id) => _counts[id] ?? 0;

  int getEffectiveTarget(Zikr zikr) => _customTargets[zikr.id] ?? zikr.target;

  List<Zikr> get filteredAzkar {
    if (_activeCategory == 'custom') return _customAzkar;
    if (_activeCategory == 'all') {
      return [...AzkarDatabase.getAllAzkar(), ..._customAzkar];
    }
    final category = AzkarDatabase.categories[_activeCategory];
    if (category == null) return [];
    final customInCategory =
        _customAzkar.where((z) => z.category == _activeCategory).toList();
    return [...category.items, ...customInCategory];
  }

  // ---------------------------------------------------------------- init
  Future<void> initialize() async {
    await _loadState();
    unawaited(_nameGpsIfNeeded());
    _tapSub = NotificationService().onTap.listen(handlePayload);
    final launch = NotificationService().launchPayload;
    if (launch != null) handlePayload(launch);
    await rescheduleAll();
    _syncWidgetsNow();
  }

  @override
  void dispose() {
    _tapSub?.cancel();
    _widgetDebounce?.cancel();
    _tickPlayer.dispose();
    _finishPlayer.dispose();
    _previewPlayer.dispose();
    super.dispose();
  }

  /// Notification tap payloads: "zikr:6", "category:morning", "tab:prayer"
  void handlePayload(String payload) {
    final parts = payload.split(':');
    if (parts.length != 2) return;
    switch (parts[0]) {
      case 'zikr':
        final id = int.tryParse(parts[1]);
        if (id != null && findZikr(id) != null) {
          _currentZikrId = id;
          _requestedTab = 0;
        }
        break;
      case 'category':
        if (AzkarDatabase.categories.containsKey(parts[1])) {
          _activeCategory = parts[1];
          _requestedTab = 1;
        }
        break;
      case 'tab':
        _requestedTab = parts[1] == 'prayer' ? 3 : 0;
        break;
    }
    notifyListeners();
    _saveState();
  }

  Map<int, int> _decodeIntMap(String? json) {
    if (json == null || json.isEmpty) return {};
    try {
      final decoded = jsonDecode(json) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(int.parse(k), (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  Future<void> _loadState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _counts = _decodeIntMap(prefs.getString('counts'));
      _customTargets = _decodeIntMap(prefs.getString('customTargets'));

      final customJson = prefs.getString('customAzkar');
      if (customJson != null) {
        final decoded = jsonDecode(customJson) as List;
        _customAzkar = decoded
            .map((j) => Zikr.fromJson(Map<String, dynamic>.from(j)))
            .toList();
      }

      _currentZikrId = prefs.getInt('currentZikrId') ?? 1;
      if (findZikr(_currentZikrId) == null) _currentZikrId = 1;
      _activeCategory = prefs.getString('activeCategory') ?? 'tasbih';
      if (_activeCategory != 'all' &&
          _activeCategory != 'custom' &&
          !AzkarDatabase.categories.containsKey(_activeCategory)) {
        _activeCategory = 'tasbih';
      }
      final themeIndex = prefs.getInt('themeIndex') ?? 0;
      _currentTheme =
          AppTheme.values[themeIndex.clamp(0, AppTheme.values.length - 1)];
      _soundEnabled = prefs.getBool('soundEnabled') ?? true;
      _vibrationEnabled = prefs.getBool('vibrationEnabled') ?? true;
      _currentLocale = prefs.getString('currentLocale') ?? 'ar';

      _morningNotification = prefs.getBool('morningNotification') ?? true;
      _eveningNotification = prefs.getBool('eveningNotification') ?? true;
      _sleepNotification = prefs.getBool('sleepNotification') ?? false;
      _dailyNotification = prefs.getBool('dailyNotification') ?? false;
      _morningMinutes = prefs.getInt('morningMinutes') ?? _morningMinutes;
      _eveningMinutes = prefs.getInt('eveningMinutes') ?? _eveningMinutes;
      _sleepMinutes = prefs.getInt('sleepMinutes') ?? _sleepMinutes;

      _salawatEnabled = prefs.getBool('salawatEnabled') ?? true;
      _salawatInterval = prefs.getInt('salawatInterval') ?? 60;
      _salawatStart = prefs.getInt('salawatStart') ?? 8;
      _salawatEnd = prefs.getInt('salawatEnd') ?? 23;
      _salawatVoice = prefs.getString('salawatVoice') ?? 'salawat_1';
      _salawatRespectSilent = prefs.getBool('salawatRespectSilent') ?? false;
      _adhanEnabled = prefs.getBool('adhanEnabled') ?? false;
      _adhanId = prefs.getString('adhanId') ?? 'makkah_mulla';
      _fajrAdhanId = prefs.getString('fajrAdhanId') ?? 'same';
      final ap = prefs.getString('adhanPrayers');
      if (ap != null && ap.length == 5) {
        _adhanPrayers = ap.split('').map((c) => c == '1').toList();
      }
      _adhanVolumeStop = prefs.getBool('adhanVolumeStop') ?? true;
      _adhanFlipStop = prefs.getBool('adhanFlipStop') ?? true;
      _hijriAdjust = prefs.getInt('hijriAdjust') ?? 0;

      _cityKey = prefs.getString('cityKey') ?? 'cairo';
      _gpsLat = prefs.getDouble('gpsLat');
      _gpsLng = prefs.getDouble('gpsLng');
      _gpsName = prefs.getString('gpsName');
      _methodOverride = prefs.getString('methodOverride') ?? 'auto';
      _timeOffset = prefs.getInt('timeOffset') ?? 0;
      _prayerAtTime = prefs.getBool('prayerAtTime') ?? true;
      _prayerBefore = prefs.getInt('prayerBefore') ?? 10;
      _preSound = prefs.getString('preAlertSound') ?? 'recorded';
      // v2.11 had only the phone voice: move everyone to the real recordings once
      if (prefs.getBool('preSoundV2') != true) {
        if (_preSound == 'voice') _preSound = 'recorded';
        await prefs.setBool('preSoundV2', true);
      }
      _fajrHaram = prefs.getBool('fajrHaram') ?? true;
      _qiyam = prefs.getBool('qiyamAlarm') ?? false;
      _afterPrayerAzkar = prefs.getBool('afterPrayerAzkar') ?? true;

      notifyListeners();
    } catch (e) {
      debugPrint('Error loading state: $e');
    }
  }

  /// Called when the app returns to foreground: the home-screen orb widget
  /// may have changed counts while the app was in the background.
  Future<void> reloadFromDisk() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      _counts = _decodeIntMap(prefs.getString('counts'));
      _currentZikrId = prefs.getInt('currentZikrId') ?? _currentZikrId;
      if (findZikr(_currentZikrId) == null) _currentZikrId = 1;
      notifyListeners();

      // re-plan prayer alerts once per day so they never run out
      final today = DateTime.now();
      final stamp = '${today.year}-${today.month}-${today.day}';
      if (prefs.getString('lastScheduleDay') != stamp) {
        await rescheduleAll();
      }
      _syncWidgetsNow();
    } catch (e) {
      debugPrint('reload failed: $e');
    }
  }

  Future<void> _saveState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'counts', jsonEncode(_counts.map((k, v) => MapEntry('$k', v))));
      await prefs.setString('customTargets',
          jsonEncode(_customTargets.map((k, v) => MapEntry('$k', v))));
      await prefs.setString(
          'customAzkar', jsonEncode(_customAzkar.map((z) => z.toJson()).toList()));
      await prefs.setInt('currentZikrId', _currentZikrId);
      await prefs.setString('activeCategory', _activeCategory);
      await prefs.setInt('themeIndex', _currentTheme.index);
      await prefs.setBool('soundEnabled', _soundEnabled);
      await prefs.setBool('vibrationEnabled', _vibrationEnabled);
      await prefs.setString('currentLocale', _currentLocale);

      await prefs.setBool('morningNotification', _morningNotification);
      await prefs.setBool('eveningNotification', _eveningNotification);
      await prefs.setBool('sleepNotification', _sleepNotification);
      await prefs.setBool('dailyNotification', _dailyNotification);
      await prefs.setInt('morningMinutes', _morningMinutes);
      await prefs.setInt('eveningMinutes', _eveningMinutes);
      await prefs.setInt('sleepMinutes', _sleepMinutes);

      await prefs.setBool('salawatEnabled', _salawatEnabled);
      await prefs.setInt('salawatInterval', _salawatInterval);
      await prefs.setInt('salawatStart', _salawatStart);
      await prefs.setInt('salawatEnd', _salawatEnd);
      await prefs.setString('salawatVoice', _salawatVoice);
      await prefs.setBool('salawatRespectSilent', _salawatRespectSilent);
      await prefs.setBool('adhanEnabled', _adhanEnabled);
      await prefs.setString('adhanId', _adhanId);
      await prefs.setString('fajrAdhanId', _fajrAdhanId);
      await prefs.setString(
          'adhanPrayers', _adhanPrayers.map((b) => b ? '1' : '0').join());
      await prefs.setBool('adhanVolumeStop', _adhanVolumeStop);
      await prefs.setBool('adhanFlipStop', _adhanFlipStop);
      await prefs.setInt('hijriAdjust', _hijriAdjust);

      await prefs.setString('cityKey', _cityKey);
      if (_gpsLat != null) await prefs.setDouble('gpsLat', _gpsLat!);
      if (_gpsLng != null) await prefs.setDouble('gpsLng', _gpsLng!);
      if (_gpsName != null) await prefs.setString('gpsName', _gpsName!);
      await prefs.setString('methodOverride', _methodOverride);
      await prefs.setInt('timeOffset', _timeOffset);
      await prefs.setBool('prayerAtTime', _prayerAtTime);
      await prefs.setInt('prayerBefore', _prayerBefore);
      await prefs.setString('preAlertSound', _preSound);
      await prefs.setBool('fajrHaram', _fajrHaram);
      await prefs.setBool('qiyamAlarm', _qiyam);
      await prefs.setBool('afterPrayerAzkar', _afterPrayerAzkar);
    } catch (e) {
      debugPrint('Error saving state: $e');
    }
  }

  // ---------------------------------------------------------------- counting
  void selectZikr(int id) {
    _currentZikrId = id;
    notifyListeners();
    _saveState();
    _scheduleWidgetSync();
  }

  /// Select a zikr and jump to the counter (orb) tab.
  void sendToOrb(int id) {
    _currentZikrId = id;
    _requestedTab = 0;
    notifyListeners();
    _saveState();
    _scheduleWidgetSync();
  }

  void setCategory(String category) {
    _activeCategory = category;
    notifyListeners();
    _saveState();
  }

  void _feedback({required bool reachedTarget}) {
    if (_soundEnabled) {
      _tickPlayer.stop().then((_) {
        _tickPlayer.play(AssetSource('sounds/tick.wav'),
            mode: PlayerMode.lowLatency);
      });
    }
    if (_vibrationEnabled) {
      if (reachedTarget) {
        Vibration.vibrate(pattern: [0, 100, 50, 100]);
      } else {
        Vibration.vibrate(duration: 30);
      }
    }
  }

  /// Count any zikr by id (used by the orb and by quick-count in the library).
  /// Returns true when this tap completed the target.
  bool incrementZikr(int id, {bool fromOrb = false}) {
    final zikr = findZikr(id);
    if (zikr == null) return false;
    final newCount = (_counts[id] ?? 0) + 1;
    final target = getEffectiveTarget(zikr);
    _counts[id] = newCount;
    final completedNow = target > 0 && newCount == target;

    _feedback(reachedTarget: target > 0 && newCount >= target);

    if (completedNow) {
      if (_soundEnabled) {
        _finishPlayer.stop().then((_) {
          _finishPlayer.play(AssetSource('sounds/finish.wav'));
        });
      }
      if (fromOrb) {
        _isCompleted = true;
        Future.delayed(const Duration(seconds: 3), () {
          _isCompleted = false;
          notifyListeners();
        });
      }
    }
    notifyListeners();
    _saveState();
    _scheduleWidgetSync();
    return completedNow;
  }

  Future<void> increment() async {
    incrementZikr(_currentZikrId, fromOrb: true);
  }

  void resetZikr(int id) {
    _counts[id] = 0;
    notifyListeners();
    _saveState();
    _scheduleWidgetSync();
  }

  void resetCurrent() => resetZikr(_currentZikrId);

  void resetAll() {
    _counts.clear();
    notifyListeners();
    _saveState();
    _scheduleWidgetSync();
  }

  void setCustomTarget(int zikrId, int target) {
    _customTargets[zikrId] = target;
    notifyListeners();
    _saveState();
    _scheduleWidgetSync();
  }

  void addCustomZikr(String text, int target, String category) {
    final id = DateTime.now().millisecondsSinceEpoch;
    _customAzkar.add(Zikr(
      id: id,
      text: text,
      target: target,
      category: category,
      isCustom: true,
    ));
    notifyListeners();
    _saveState();
  }

  void updateCustomZikr(int id, String text, int target) {
    final index = _customAzkar.indexWhere((z) => z.id == id);
    if (index >= 0) {
      _customAzkar[index] =
          _customAzkar[index].copyWith(text: text, target: target);
      notifyListeners();
      _saveState();
      _scheduleWidgetSync();
    }
  }

  void deleteCustomZikr(int id) {
    _customAzkar.removeWhere((z) => z.id == id);
    _counts.remove(id);
    _customTargets.remove(id);
    if (_currentZikrId == id) _currentZikrId = 1;
    notifyListeners();
    _saveState();
    _scheduleWidgetSync();
  }

  void nextZikr() {
    final list = filteredAzkar;
    if (list.isEmpty) return;
    final currentIndex = list.indexWhere((z) => z.id == _currentZikrId);
    _currentZikrId = list[(currentIndex + 1) % list.length].id;
    notifyListeners();
    _saveState();
    _scheduleWidgetSync();
  }

  // ---------------------------------------------------------------- settings
  void setTheme(AppTheme theme) {
    _currentTheme = theme;
    notifyListeners();
    _saveState();
  }

  void cycleTheme() {
    _currentTheme =
        AppTheme.values[(_currentTheme.index + 1) % AppTheme.values.length];
    notifyListeners();
    _saveState();
  }

  void toggleSound() {
    _soundEnabled = !_soundEnabled;
    notifyListeners();
    _saveState();
  }

  void toggleVibration() {
    _vibrationEnabled = !_vibrationEnabled;
    notifyListeners();
    _saveState();
  }

  void setLocale(String locale) {
    _currentLocale = locale;
    notifyListeners();
    _saveState();
  }

  // ---------------------------------------------------------------- reminders
  Future<void> _applyDailyReminders() async {
    final ns = NotificationService();
    if (_morningNotification) {
      await ns.scheduleDaily(NotificationIds.morning, 'أذكار الصباح 🌅',
          'حان وقت أذكار الصباح، نوّر يومك بذكر الله', _morningMinutes ~/ 60,
          _morningMinutes % 60,
          payload: 'category:morning');
    } else {
      await ns.cancel(NotificationIds.morning);
    }
    if (_eveningNotification) {
      await ns.scheduleDaily(NotificationIds.evening, 'أذكار المساء 🌙',
          'حان وقت أذكار المساء، اختم يومك بذكر الله', _eveningMinutes ~/ 60,
          _eveningMinutes % 60,
          payload: 'category:evening');
    } else {
      await ns.cancel(NotificationIds.evening);
    }
    if (_sleepNotification) {
      await ns.scheduleDaily(NotificationIds.sleep, 'أذكار النوم 😴',
          'لا تنسَ أذكار النوم وآية الكرسي', _sleepMinutes ~/ 60,
          _sleepMinutes % 60,
          payload: 'category:sleep');
    } else {
      await ns.cancel(NotificationIds.sleep);
    }
    if (_dailyNotification) {
      await ns.scheduleDaily(NotificationIds.daily, 'تذكير يومي 📿',
          'هل قرأت وردك من الأذكار اليوم؟', 12, 0,
          payload: 'tab:counter');
    } else {
      await ns.cancel(NotificationIds.daily);
    }
  }

  Future<void> _applySalawat() => NotificationService().scheduleSalawat(
        enabled: _salawatEnabled,
        intervalMinutes: _salawatInterval,
        startHour: _salawatStart,
        endHour: _salawatEnd,
        voice: _salawatVoice,
        respectSilent: _salawatRespectSilent,
      );

  Future<void> _applyPrayers() async {
    final days = PrayerTimesCalculator.forDays(city, 7);
    // voice / chime alerts are played natively; only the plain "notification"
    // choice keeps the old notification-sound alert
    final nativePre = _prayerBefore > 0 && _preSound != 'notification';
    await NativeBridge.configurePreAlert(
        enabled: nativePre,
        minutes: _prayerBefore,
        sound: _preSound,
        fajrHaram: _fajrHaram,
        qiyam: _qiyam);
    await NotificationService().schedulePrayers(
      days: days.map((d) => d.fivePrayers).toList(),
      names: PrayerTimesCalculator.fivePrayerNamesAr,
      // when the adhan plays, it brings its own notification
      atTime: _prayerAtTime && !_adhanEnabled,
      beforeMinutes: nativePre ? 0 : _prayerBefore,
      afterAzkar: _afterPrayerAzkar,
      cityName: city.nameAr,
    );
  }

  /// (Re)plans every notification. Safe to call any time.
  Future<void> rescheduleAll() async {
    await NotificationService().refreshExactPermission();
    await _applyDailyReminders();
    await _applySalawat();
    await _applyPrayers();
    await applyAdhan();
    try {
      final prefs = await SharedPreferences.getInstance();
      final t = DateTime.now();
      await prefs.setString('lastScheduleDay', '${t.year}-${t.month}-${t.day}');
    } catch (_) {}
    notifyListeners();
  }

  // kept for main.dart compatibility
  Future<void> scheduleDefaultReminders() => rescheduleAll();

  void toggleMorningNotification() {
    _morningNotification = !_morningNotification;
    _afterReminderChange();
  }

  void toggleEveningNotification() {
    _eveningNotification = !_eveningNotification;
    _afterReminderChange();
  }

  void toggleSleepNotification() {
    _sleepNotification = !_sleepNotification;
    _afterReminderChange();
  }

  void toggleDailyNotification() {
    _dailyNotification = !_dailyNotification;
    _afterReminderChange();
  }

  void setReminderTime(String which, int minutes) {
    switch (which) {
      case 'morning':
        _morningMinutes = minutes;
        _morningNotification = true;
        break;
      case 'evening':
        _eveningMinutes = minutes;
        _eveningNotification = true;
        break;
      case 'sleep':
        _sleepMinutes = minutes;
        _sleepNotification = true;
        break;
    }
    _afterReminderChange();
  }

  void _afterReminderChange() {
    notifyListeners();
    _saveState().then((_) => _applyDailyReminders());
  }

  void setSalawat({
    bool? enabled,
    int? interval,
    int? start,
    int? end,
    String? voice,
    bool? respectSilent,
  }) {
    if (respectSilent != null) _salawatRespectSilent = respectSilent;
    if (enabled != null) _salawatEnabled = enabled;
    if (interval != null) _salawatInterval = interval;
    if (start != null) _salawatStart = start;
    if (end != null) _salawatEnd = end;
    if (voice != null) _salawatVoice = voice;
    notifyListeners();
    _saveState().then((_) => _applySalawat());
  }

  /// Plays the salawat voice inside the app (preview).
  Future<void> previewSalawatVoice([String? voice]) async {
    final v = voice ?? _salawatVoice;
    if (v == 'silent') return;
    try {
      await _previewPlayer.stop();
      await _previewPlayer.play(AssetSource('sounds/$v.mp3'));
    } catch (e) {
      debugPrint('preview failed: $e');
    }
  }

  void setPreAlertExtras({bool? fajrHaram, bool? qiyam}) {
    if (fajrHaram != null) _fajrHaram = fajrHaram;
    if (qiyam != null) _qiyam = qiyam;
    notifyListeners();
    _saveState().then((_) => _applyPrayers());
  }

  void setPreSound(String sound) {
    _preSound = sound;
    notifyListeners();
    _saveState().then((_) => _applyPrayers());
  }

  void setPrayerSettings({
    String? cityKey,
    bool? atTime,
    int? before,
    bool? afterAzkar,
    String? method,
    int? timeOffset,
  }) {
    if (cityKey != null) _cityKey = cityKey;
    if (method != null) _methodOverride = method;
    if (timeOffset != null) _timeOffset = timeOffset;
    if (atTime != null) _prayerAtTime = atTime;
    if (before != null) _prayerBefore = before;
    if (afterAzkar != null) _afterPrayerAzkar = afterAzkar;
    notifyListeners();
    _saveState().then((_) async {
      await _applyPrayers();
      _syncWidgetsNow();
    });
  }

  /// Name of the place for a GPS position: the phone's geocoder (Arabic),
  /// otherwise the nearest listed city (within 60 km).
  Future<String?> _resolvePlaceName(double lat, double lng) async {
    final g = await NativeBridge.placeName(lat, lng);
    if (g != null && g.isNotEmpty) {
      return g.replaceAll(RegExp(r'^(محافظة|مدينة)\s+'), '');
    }
    return _nearestCityName(lat, lng);
  }

  String? _nearestCityName(double lat, double lng) {
    double best = double.infinity;
    City? bestCity;
    for (final c in PrayerTimesCalculator.cities) {
      final d = _distKm(lat, lng, c.lat, c.lng);
      if (d < best) {
        best = d;
        bestCity = c;
      }
    }
    if (bestCity == null || best > 60) return null;
    return bestCity.nameAr.split('،').first.trim();
  }

  static double _distKm(double a1, double o1, double a2, double o2) {
    const r = 6371.0;
    final p1 = a1 * math.pi / 180, p2 = a2 * math.pi / 180;
    final dp = (a2 - a1) * math.pi / 180, dl = (o2 - o1) * math.pi / 180;
    final h = math.sin(dp / 2) * math.sin(dp / 2) +
        math.cos(p1) * math.cos(p2) * math.sin(dl / 2) * math.sin(dl / 2);
    return 2 * r * math.asin(math.min(1, math.sqrt(h)));
  }

  /// Older installs saved GPS without a place name: name it once.
  Future<void> _nameGpsIfNeeded() async {
    if (_cityKey != 'gps' || !hasGps || _gpsName != null) return;
    _gpsName = _nearestCityName(_gpsLat!, _gpsLng!);
    if (_gpsName != null) notifyListeners();
    final g = await _resolvePlaceName(_gpsLat!, _gpsLng!);
    if (g != null) _gpsName = g;
    if (_gpsName != null) {
      notifyListeners();
      await _saveState();
      _syncWidgetsNow();
    }
  }

  /// Detects the location by GPS. Returns null on success or an Arabic error message.
  Future<String?> useGpsLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        await Geolocator.openLocationSettings();
        return 'شغّل خدمة الموقع (GPS) ثم حاول مرة أخرى';
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        return 'اسمح للتطبيق بالوصول للموقع من الإعدادات';
      }
      if (perm == LocationPermission.denied) {
        return 'لم يتم السماح بالوصول للموقع';
      }
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 25),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }
      if (pos == null) return 'تعذّر تحديد الموقع، حاول في مكان مفتوح';
      _gpsLat = pos.latitude;
      _gpsLng = pos.longitude;
      _gpsName = await _resolvePlaceName(pos.latitude, pos.longitude);
      setPrayerSettings(cityKey: 'gps');
      return null;
    } catch (e) {
      return 'تعذّر تحديد الموقع';
    }
  }

  // ---------------------------------------------------------------- adhan
  Future<void> applyAdhan() async {
    final path = await AdhanService.pathOf(_adhanId);
    final fajrPath = _fajrAdhanId == 'same'
        ? ''
        : await AdhanService.pathOf(_fajrAdhanId);
    await NativeBridge.configureAdhan(
      enabled: _adhanEnabled,
      perPrayer: _adhanPrayers,
      path: path,
      fajrPath: fajrPath,
      volumeStop: _adhanVolumeStop,
      flipStop: _adhanFlipStop,
    );
  }

  void setAdhan({
    bool? enabled,
    String? id,
    String? fajrId,
    int? togglePrayer,
    bool? volumeStop,
    bool? flipStop,
  }) {
    if (enabled != null) _adhanEnabled = enabled;
    if (id != null) _adhanId = id;
    if (fajrId != null) _fajrAdhanId = fajrId;
    if (togglePrayer != null) {
      _adhanPrayers = List.of(_adhanPrayers);
      _adhanPrayers[togglePrayer] = !_adhanPrayers[togglePrayer];
    }
    if (volumeStop != null) _adhanVolumeStop = volumeStop;
    if (flipStop != null) _adhanFlipStop = flipStop;
    notifyListeners();
    _saveState().then((_) async {
      await applyAdhan();
      await _applyPrayers();
    });
  }

  void setHijriAdjust(int v) {
    _hijriAdjust = v.clamp(-2, 2);
    notifyListeners();
    _saveState();
  }

  Future<void> requestExactAlarms() async {
    await NotificationService().requestExactPermission();
    await rescheduleAll();
  }

  Future<void> showTestNotification() async {
    if (_vibrationEnabled) Vibration.vibrate(duration: 100);
    await NotificationService().showInstantNotification(
      'تجربة الإشعارات ✅',
      'الإشعارات تعمل بنجاح. التذكيرات المجدولة الآن: ${await NotificationService().pendingCount()}',
    );
  }

  Future<void> testSalawatNotification() =>
      NotificationService().showSalawatNow(_salawatVoice);

  // ---------------------------------------------------------------- widgets
  void _scheduleWidgetSync() {
    _widgetDebounce?.cancel();
    _widgetDebounce =
        Timer(const Duration(milliseconds: 600), _syncWidgetsNow);
  }

  /// Writes the data the native widgets read, then asks them to redraw.
  Future<void> _syncWidgetsNow() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final z = currentZikr;
      if (z != null) {
        await prefs.setString('w_zikr_text', z.text);
        await prefs.setString('w_zikr_target', '${getEffectiveTarget(z)}');
      }

      final days = PrayerTimesCalculator.forDays(city, 7);
      await prefs.setString(
        'w_prayer_json',
        jsonEncode({
          'city': city.nameAr,
          'names': PrayerTimesCalculator.prayerNamesAr,
          'days': days
              .map((d) => d.allTimes.map((t) => t.millisecondsSinceEpoch).toList())
              .toList(),
        }),
      );

      final tips = <String>[
        for (final e in AzkarDatabase.encouragements)
          '${e['text']}\n${e['source']}',
      ];
      await prefs.setString('w_tips_json', jsonEncode(tips));
      await NativeBridge.updateWidgets();
      await NativeBridge.rescheduleAdhan();
    } catch (e) {
      debugPrint('widget sync failed: $e');
    }
  }

  Future<void> syncWidgets() => _syncWidgetsNow();
}
