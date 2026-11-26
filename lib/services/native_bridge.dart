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

  /// Opens the system screen to exempt the app from battery optimisation.
  static Future<void> openBatterySettings() async {
    try {
      await _channel.invokeMethod('openBatterySettings');
    } catch (e) {
      debugPrint('openBatterySettings failed: $e');
    }
  }
}
