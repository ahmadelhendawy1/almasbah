/// Native Bridge
/// Talks to MainActivity.kt: device timezone, home-screen widget refresh.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _channel = MethodChannel('al_masbah/native');

  /// IANA timezone id of the device, e.g. "Africa/Cairo".
  static Future<String?> getTimeZone() async {
    try {
      return await _channel.invokeMethod<String>('getTimeZone');
    } catch (e) {
      debugPrint('getTimeZone failed: $e');
      return null;
    }
  }

  /// Ask Android to redraw all home-screen widgets (orb, prayer, reminders).
  static Future<void> updateWidgets() async {
    try {
      await _channel.invokeMethod('updateWidgets');
    } catch (e) {
      debugPrint('updateWidgets failed: $e');
    }
  }

  /// Ask the launcher to pin a widget (Android 8+). kind: orb | prayer | reminder
  static Future<bool> pinWidget(String kind) async {
    try {
      return await _channel.invokeMethod<bool>('pinWidget', {'kind': kind}) ??
          false;
    } catch (e) {
      debugPrint('pinWidget failed: $e');
      return false;
    }
  }

  /// Native salawat voice reminder (AlarmManager + MediaPlayer).
  static Future<void> configureSalawat({
    required bool enabled,
    required int interval,
    required int start,
    required int end,
    required String voice,
    bool respectSilent = false,
  }) async {
    try {
      await _channel.invokeMethod('configureSalawat', {
        'enabled': enabled,
        'interval': interval,
        'start': start,
        'end': end,
        'voice': voice,
        'respectSilent': respectSilent,
      });
    } catch (e) {
      debugPrint('configureSalawat failed: $e');
    }
  }

  /// Plays the salawat voice now and shows the reminder notification.
  static Future<void> playSalawat(String voice) async {
    try {
      await _channel.invokeMethod('playSalawat', {'voice': voice});
    } catch (e) {
      debugPrint('playSalawat failed: $e');
    }
  }

  static Future<String> salawatStatus() async {
    try {
      return await _channel.invokeMethod<String>('salawatStatus') ?? '';
    } catch (_) {
      return '';
    }
  }

  // ---------------- adhan
  static Future<void> configureAdhan({
    required bool enabled,
    required List<bool> perPrayer,
    required String path,
    required String fajrPath,
    required bool volumeStop,
    required bool flipStop,
  }) async {
    try {
      await _channel.invokeMethod('configureAdhan', {
        'enabled': enabled,
        'perPrayer': perPrayer,
        'path': path,
        'fajrPath': fajrPath,
        'volumeStop': volumeStop,
        'flipStop': flipStop,
      });
    } catch (e) {
      debugPrint('configureAdhan failed: $e');
    }
  }

  static Future<bool> batteryUnrestricted() async {
    try {
      return await _channel.invokeMethod<bool>('batteryUnrestricted') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestBatteryUnrestricted() async {
    try {
      await _channel.invokeMethod('requestBatteryUnrestricted');
    } catch (_) {}
  }

  static Future<bool> openAutostart() async {
    try {
      return await _channel.invokeMethod<bool>('openAutostart') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String> manufacturer() async {
    try {
      return await _channel.invokeMethod<String>('manufacturer') ?? '';
    } catch (_) {
      return '';
    }
  }

  static Future<String> adhanStatus() async {
    try {
      return await _channel.invokeMethod<String>('adhanStatus') ?? '';
    } catch (_) {
      return '';
    }
  }

  static Future<void> rescheduleAdhan() async {
    try {
      await _channel.invokeMethod('rescheduleAdhan');
    } catch (_) {}
  }

  static Future<bool> previewAdhan(String path) async {
    try {
      return await _channel.invokeMethod<bool>('previewAdhan', {'path': path}) ?? false;
    } catch (_) {
      return false;
    }
  }

  // ---------------- voice / sound alert before prayer
  static Future<void> configurePreAlert({
    required bool enabled,
    required int minutes,
    required String sound,
    required bool fajrHaram,
    required bool qiyam,
  }) async {
    try {
      await _channel.invokeMethod('configurePreAlert', {
        'enabled': enabled,
        'minutes': minutes,
        'sound': sound,
        'fajrHaram': fajrHaram,
        'qiyam': qiyam,
      });
    } catch (e) {
      debugPrint('configurePreAlert failed: $e');
    }
  }

  static Future<String> preAlertStatus() async {
    try {
      return await _channel.invokeMethod<String>('preAlertStatus') ?? '';
    } catch (_) {
      return '';
    }
  }

  /// [prayer] 0 fajr .. 4 isha
  static Future<bool> previewPreAlert(String sound, int prayer) async {
    try {
      return await _channel.invokeMethod<bool>(
              'previewPreAlert', {'sound': sound, 'prayer': prayer}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// -1 not tried yet, 1 Arabic voice works, 0 no Arabic voice on this phone
  static Future<int> ttsArabicStatus() async {
    try {
      return await _channel.invokeMethod<int>('ttsArabicStatus') ?? -1;
    } catch (_) {
      return -1;
    }
  }

  static Future<void> openTtsSettings() async {
    try {
      await _channel.invokeMethod('openTtsSettings');
    } catch (_) {}
  }

  static Future<void> openUrl(String url) async {
    try {
      await _channel.invokeMethod('openUrl', {'url': url});
    } catch (_) {}
  }

  /// Arabic place name for a GPS position (Android Geocoder), or null.
  static Future<String?> placeName(double lat, double lng) async {
    try {
      return await _channel.invokeMethod<String>('placeName', {'lat': lat, 'lng': lng});
    } catch (_) {
      return null;
    }
  }

  static Future<void> stopAudio() async {
    try {
      await _channel.invokeMethod('stopAudio');
    } catch (_) {}
  }

  static Future<String> filesDir() async {
    return await _channel.invokeMethod<String>('filesDir') ?? '';
  }

  // ---------------- hijri (Umm al-Qura, Android ICU)
  /// [year, month, day]
  static Future<List<int>?> hijriOf(DateTime date, int adjust) async {
    try {
      final r = await _channel.invokeMethod<List<dynamic>>('hijriFromGregorian', {
        'millis': DateTime(date.year, date.month, date.day, 12).millisecondsSinceEpoch,
        'adjust': adjust,
      });
      return r?.map((e) => (e as num).toInt()).toList();
    } catch (_) {
      return null;
    }
  }

  /// {length, start(DateTime of day 1)}
  static Future<Map<String, dynamic>?> hijriMonth(int year, int month, int adjust) async {
    try {
      final r = await _channel.invokeMethod<Map<dynamic, dynamic>>('hijriMonth', {
        'year': year,
        'month': month,
        'adjust': adjust,
      });
      if (r == null) return null;
      final start = DateTime.fromMillisecondsSinceEpoch((r['start'] as num).toInt());
      return {
        'length': (r['length'] as num).toInt(),
        'start': DateTime(start.year, start.month, start.day),
      };
    } catch (_) {
      return null;
    }
  }

  /// Opens the system screen to exempt the app from battery optimisation.
  static Future<void> openBatterySettings() async {
    try {
      await _channel.invokeMethod('openBatterySettings');
    } catch (e) {
      debugPrint('openBatterySettings failed: $e');
    }
  }
}
