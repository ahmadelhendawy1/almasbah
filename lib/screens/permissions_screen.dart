/// First-launch permissions screen.
/// Explains and requests everything the app needs so reminders, the salawat
/// voice and the adhan work on time: notifications, exact alarms, no battery
/// restriction, OEM auto-start, and location (prayer times + Qibla).
library;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/app_state.dart';
import '../services/native_bridge.dart';
import '../services/notification_service.dart';
import '../theme/app_themes.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  static const String doneKey = 'permissionsOnboardingDone';

  /// Shows the screen once (first launch).
  static Future<void> showIfNeeded(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(doneKey) == true) return;
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PermissionsScreen()),
    );
  }

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

enum _Perm { notifications, exactAlarm, battery, autostart, location }

class _PermissionsScreenState extends State<PermissionsScreen>
    with WidgetsBindingObserver {
  final Map<_Perm, bool> _granted = {};
  bool _chain = false; // "grant all" in progress
  bool _autostartOpened = false;
  bool _needsAutostart = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    final m = (await NativeBridge.manufacturer()).toLowerCase();
    _needsAutostart = ['oppo', 'realme', 'oneplus', 'xiaomi', 'redmi', 'poco', 'vivo',
            'iqoo', 'huawei', 'honor', 'asus', 'infinix', 'tecno', 'itel']
        .any(m.contains);
    final prefs = await SharedPreferences.getInstance();
    _autostartOpened = prefs.getBool('autostartOpened') ?? false;
    await _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh().then((_) {
        if (_chain) _next();
      });
    }
  }

  Future<void> _refresh() async {
    final ns = NotificationService();
    final perm = await Geolocator.checkPermission();
    _granted[_Perm.notifications] = await ns.notificationsEnabled();
    _granted[_Perm.exactAlarm] = await ns.refreshExactPermission();
    _granted[_Perm.battery] = await NativeBridge.batteryUnrestricted();
    _granted[_Perm.autostart] = !_needsAutostart || _autostartOpened;
    _granted[_Perm.location] = perm == LocationPermission.always ||
        perm == LocationPermission.whileInUse;
    if (mounted) setState(() {});
  }

  bool get _allDone => _Perm.values.every((p) => _granted[p] == true);

  Future<void> _request(_Perm p) async {
    final ns = NotificationService();
    switch (p) {
      case _Perm.notifications:
        await ns.requestNotificationPermission();
        break;
      case _Perm.exactAlarm:
        await ns.requestExactPermission();
        break;
      case _Perm.battery:
        await NativeBridge.requestBatteryUnrestricted();
        break;
      case _Perm.autostart:
        await NativeBridge.openAutostart();
        _autostartOpened = true;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('autostartOpened', true);
        break;
      case _Perm.location:
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm == LocationPermission.deniedForever) {
          await Geolocator.openAppSettings();
        } else if (perm == LocationPermission.whileInUse ||
            perm == LocationPermission.always) {
          if (mounted) context.read<AppState>().useGpsLocation();
        }
        break;
    }
    await _refresh();
  }

  /// Requests the next missing permission; continues after returning from settings.
  Future<void> _next() async {
    for (final p in _Perm.values) {
      if (_granted[p] != true) {
        await _request(p);
        // permissions that stay in-app (dialogs) continue immediately
        if (p == _Perm.notifications || p == _Perm.location) {
          if (_granted[p] == true) continue;
        }
        return; // wait for the user to come back from a settings screen
      }
    }
    _chain = false;
    if (mounted) setState(() {});
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PermissionsScreen.doneKey, true);
    if (mounted) {
      context.read<AppState>().rescheduleAll();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final t = AppThemes.getThemeData(appState.currentTheme);

    final items = [
      (_Perm.notifications, '🔔', 'الإشعارات',
          'لتذكيرك بالأذكار والصلاة على النبي ﷺ ومواقيت الصلاة'),
      (_Perm.exactAlarm, '⏰', 'المنبهات الدقيقة',
          'ليُرفع الأذان والتذكير في موعده بالضبط وليس متأخرًا'),
      (_Perm.battery, '🔋', 'إيقاف تقييد البطارية',
          'حتى لا يغلق الهاتف التطبيق فيضيع الأذان والتذكيرات'),
      if (_needsAutostart)
        (_Perm.autostart, '🚀', 'التشغيل التلقائي',
            'في هواتف realme / OPPO / شاومي: فعّل «التشغيل التلقائي» لمسبحتي من الشاشة التي ستُفتح'),
      (_Perm.location, '📍', 'الموقع',
          'لحساب مواقيت الصلاة واتجاه القبلة بدقة لمكانك'),
    ];

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: t.bgPrimary,
        body: SafeArea(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
              children: [
                const Center(child: Text('📿', style: TextStyle(fontSize: 56))),
                const SizedBox(height: 8),
                Center(
                  child: Text('أهلًا بك في مسبحتي',
                      style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: t.textPrimary)),
                ),
                const SizedBox(height: 6),
                Text(
                  'محتاجين شوية أذونات علشان الأذان والتذكيرات تشتغل في وقتها حتى والتطبيق مقفول',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, height: 1.6, color: t.textSecondary),
                ),
                const SizedBox(height: 20),
                for (final it in items) _row(t, it.$1, it.$2, it.$3, it.$4),
                const SizedBox(height: 16),
                if (!_allDone)
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _chain = true);
                      _next();
                    },
                    icon: const Icon(Icons.verified_user_rounded),
                    label: const Text('منح كل الأذونات',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 54),
                      backgroundColor: t.accentPrimary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                const SizedBox(height: 10),
                _allDone
                    ? ElevatedButton(
                        onPressed: _finish,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 54),
                          backgroundColor: t.successColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text('✓ ابدأ',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      )
                    : TextButton(
                        onPressed: _finish,
                        child: Text('تخطي الآن (يمكنك العودة من الإعدادات)',
                            style: TextStyle(color: t.textSecondary)),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(AppThemeData t, _Perm p, String icon, String title, String why) {
    final ok = _granted[p] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ok ? t.successColor.withOpacity(0.10) : t.glassBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ok ? t.successColor : t.glassBorder),
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 26)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: t.textPrimary)),
                const SizedBox(height: 2),
                Text(why,
                    style: TextStyle(fontSize: 12, height: 1.5, color: t.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ok
              ? Icon(Icons.check_circle_rounded, color: t.successColor, size: 30)
              : TextButton(
                  onPressed: () => _request(p),
                  child: const Text('سماح'),
                ),
        ],
      ),
    );
  }
}
