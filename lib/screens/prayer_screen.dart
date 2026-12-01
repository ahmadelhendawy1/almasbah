/// Prayer Screen
/// Today's prayer times, live countdown to the next prayer,
/// city selection and prayer reminders.
library;

import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/native_bridge.dart';
import '../services/prayer_times.dart';
import 'qibla_screen.dart';
import 'adhan_picker.dart';
import 'hijri_calendar_screen.dart';
import 'ramadan_screen.dart';
import '../services/adhan_service.dart';
import '../theme/app_themes.dart';
import '../l10n/app_localizations.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _countdown(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(h)}:${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final themeData = AppThemes.getThemeData(appState.currentTheme);
    final l10n = AppLocalizations(appState.currentLocale);
    final city = appState.city;
    final today = PrayerTimesCalculator.forDays(city, 1).first;
    final next = PrayerTimesCalculator.nextPrayer(city);
    final remaining = next.value.difference(DateTime.now());
    final now = DateTime.now();

    final names = PrayerTimesCalculator.prayerNamesAr;
    final icons = ['🌄', '🌅', '☀️', '🌤️', '🌇', '🌃'];
    final times = today.allTimes;
    // index of next among the six (sunrise is index 1)
    final nextIdxSix = next.key == 0 ? 0 : next.key + 1;
    final nextIsToday = next.value.day == now.day;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 120),
      child: Column(
        children: [
          // ---------- hero: next prayer
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [themeData.accentPrimary, themeData.accentSecondary],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: themeData.accentPrimary.withOpacity(0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                GestureDetector(
                  onTap: () => _pickCity(context, appState, themeData, l10n),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_on_rounded,
                          color: Colors.white, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        city.nameAr,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600),
                      ),
                      const Icon(Icons.arrow_drop_down_rounded,
                          color: Colors.white),
                    ],
                  ),
                ),
                FutureBuilder<List<int>?>(
                  future: NativeBridge.hijriOf(DateTime.now(), appState.hijriAdjust),
                  builder: (ctx, snap) => snap.data == null
                      ? const SizedBox(height: 4)
                      : Text(
                          hijriLabel(snap.data!),
                          style: TextStyle(
                              fontFamily: 'Amiri',
                              color: Colors.white.withOpacity(0.92),
                              fontSize: 14),
                        ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${l10n.get('nextPrayer')}: ${PrayerTimesCalculator.fivePrayerNamesAr[next.key]}',
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _countdown(remaining.isNegative ? Duration.zero : remaining),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 2,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  PrayerTimesCalculator.formatTime(next.value),
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.9), fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _HeroButton(
                  icon: '🧭',
                  label: l10n.get('qibla'),
                  themeData: themeData,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const QiblaScreen()),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroButton(
                  icon: '📍',
                  label: l10n.get('detectLocation'),
                  themeData: themeData,
                  onTap: () => _detectGps(context, appState),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _HeroButton(
                  icon: '📅',
                  label: 'التقويم الهجري',
                  themeData: themeData,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const HijriCalendarScreen())),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroButton(
                  icon: '🌙',
                  label: 'إمساكية رمضان',
                  themeData: themeData,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const RamadanScreen())),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ---------- six times
          Container(
            decoration: BoxDecoration(
              color: themeData.glassBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: themeData.glassBorder),
            ),
            child: Column(
              children: List.generate(6, (i) {
                final isNext = nextIsToday && i == nextIdxSix;
                final passed = times[i].isBefore(now);
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isNext
                        ? themeData.accentPrimary.withOpacity(0.14)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Text(icons[i], style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          names[i],
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 18,
                            fontWeight:
                                isNext ? FontWeight.bold : FontWeight.w500,
                            color: passed && !isNext
                                ? themeData.textSecondary
                                : themeData.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        PrayerTimesCalculator.formatTime(times[i]),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: isNext ? FontWeight.bold : FontWeight.w500,
                          color: isNext
                              ? themeData.accentPrimary
                              : passed
                                  ? themeData.textSecondary
                                  : themeData.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${l10n.get('calcMethod')}: ${PrayerTimesCalculator.methods[city.method]!.nameAr}',
            style: TextStyle(fontSize: 11, color: themeData.textSecondary),
          ),
          const SizedBox(height: 16),

          // ---------- time settings
          _Section(title: l10n.get('timeSettings'), icon: '🕰️', themeData: themeData),
          const SizedBox(height: 8),
          _DropRow<int>(
            icon: '☀️',
            title: l10n.get('summerWinter'),
            value: appState.timeOffset,
            items: {
              0: l10n.get('autoFromPhone'),
              60: l10n.get('plusHour'),
              -60: l10n.get('minusHour'),
            },
            themeData: themeData,
            onChanged: (v) => appState.setPrayerSettings(timeOffset: v ?? 0),
          ),
          const SizedBox(height: 8),
          _DropRow<String>(
            icon: '🧮',
            title: l10n.get('calcMethod'),
            value: appState.methodOverride,
            items: {
              'auto': l10n.get('autoByLocation'),
              for (final m in PrayerTimesCalculator.methods.values) m.key: m.nameAr,
            },
            themeData: themeData,
            onChanged: (v) => appState.setPrayerSettings(method: v ?? 'auto'),
          ),
          const SizedBox(height: 16),

          // ---------- adhan
          _Section(title: 'الأذان', icon: '📢', themeData: themeData),
          const SizedBox(height: 8),
          _AdhanSection(themeData: themeData),
          const SizedBox(height: 16),

          // ---------- reminders
          _Section(title: l10n.get('prayerAlerts'), icon: '🔔', themeData: themeData),
          const SizedBox(height: 8),
          _Toggle(
            icon: '🕌',
            title: l10n.get('alertAtPrayer'),
            value: appState.prayerAtTime,
            themeData: themeData,
            onChanged: (v) => appState.setPrayerSettings(atTime: v),
          ),
          const SizedBox(height: 8),
          _Toggle(
            icon: '📿',
            title: l10n.get('afterPrayerAzkarReminder'),
            value: appState.afterPrayerAzkar,
            themeData: themeData,
            onChanged: (v) => appState.setPrayerSettings(afterAzkar: v),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: themeData.glassBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: themeData.glassBorder),
            ),
            child: Row(
              children: [
                const Text('⏰', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(l10n.get('beforePrayer'),
                      style: TextStyle(
                          fontSize: 15, color: themeData.textPrimary)),
                ),
                DropdownButton<int>(
                  value: appState.prayerBefore,
                  underline: const SizedBox(),
                  dropdownColor: themeData.bgPrimary,
                  style: TextStyle(color: themeData.textPrimary, fontSize: 14),
                  items: [0, 5, 10, 15, 20, 30]
                      .map((m) => DropdownMenuItem(
                            value: m,
                            child: Text(m == 0 ? l10n.get('off') : '$m ${l10n.get('minutes')}'),
                          ))
                      .toList(),
                  onChanged: (v) => appState.setPrayerSettings(before: v ?? 0),
                ),
              ],
            ),
          ),
          if (appState.prayerBefore > 0) ...[
            const SizedBox(height: 8),
            _PreAlertSoundSection(themeData: themeData),
          ],
          const SizedBox(height: 8),
          _QiyamToggle(themeData: themeData),
          if (!appState.exactAlarmsAllowed) ...[
            const SizedBox(height: 10),
            _WarningCard(
              themeData: themeData,
              text: l10n.get('exactAlarmWarning'),
              action: l10n.get('allow'),
              onTap: appState.requestExactAlarms,
            ),
          ],
          const SizedBox(height: 16),

          // ---------- widget
          _Section(title: l10n.get('homeWidgets'), icon: '🧩', themeData: themeData),
          const SizedBox(height: 8),
          _WidgetButtons(themeData: themeData, l10n: l10n),
        ],
      ),
    );
  }

  Future<void> _detectGps(BuildContext context, AppState appState) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
        const SnackBar(content: Text('📍 جارِ تحديد موقعك...'), duration: Duration(seconds: 3)));
    final err = await appState.useGpsLocation();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
        content: Text(err ?? '✅ تم تحديد موقعك وتحديث المواقيت والقبلة')));
  }

  void _pickCity(BuildContext context, AppState appState,
      AppThemeData themeData, AppLocalizations l10n) {
    showModalBottomSheet(
      context: context,
      backgroundColor: themeData.bgPrimary,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(builder: (ctx, setSheet) {
        final results = PrayerTimesCalculator.search(query);
        return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        builder: (ctx, scroll) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: themeData.textSecondary.withOpacity(0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                l10n.get('chooseCity'),
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: themeData.textPrimary,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                autofocus: false,
                onChanged: (v) => setSheet(() => query = v),
                style: TextStyle(color: themeData.textPrimary),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: themeData.glassBg,
                  prefixIcon: Icon(Icons.search_rounded,
                      color: themeData.textSecondary),
                  hintText: l10n.get('searchCity'),
                  hintStyle: TextStyle(color: themeData.textSecondary),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                controller: scroll,
                children: [
                  ListTile(
                    leading: Icon(Icons.my_location_rounded,
                        color: themeData.accentPrimary),
                    title: Text(l10n.get('detectLocation'),
                        style: TextStyle(
                            color: themeData.textPrimary,
                            fontWeight: FontWeight.bold)),
                    subtitle: appState.hasGps
                        ? Text(
                            '${appState.gpsLat!.toStringAsFixed(3)}, ${appState.gpsLng!.toStringAsFixed(3)}',
                            style: TextStyle(color: themeData.textSecondary))
                        : null,
                    trailing: appState.cityKey == 'gps'
                        ? Icon(Icons.check_circle, color: themeData.successColor)
                        : null,
                    onTap: () {
                      Navigator.pop(ctx);
                      _detectGps(context, appState);
                    },
                  ),
                  const Divider(),
                  if (results.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(l10n.get('cityNotFound'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: themeData.textSecondary)),
                    ),
                  ...results.map((c) {
                  final active = c.key == appState.cityKey;
                  return ListTile(
                    leading: Icon(
                      active
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: themeData.accentPrimary,
                    ),
                    title: Text(c.nameAr,
                        style: TextStyle(color: themeData.textPrimary)),
                    onTap: () {
                      appState.setPrayerSettings(cityKey: c.key);
                      Navigator.pop(ctx);
                    },
                  );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
      );
      });
      },
    );
  }
}

class _WidgetButtons extends StatelessWidget {
  final AppThemeData themeData;
  final AppLocalizations l10n;
  const _WidgetButtons({required this.themeData, required this.l10n});

  @override
  Widget build(BuildContext context) {
    Widget btn(String icon, String label, String kind) => Expanded(
          child: GestureDetector(
            onTap: () async {
              final ok = await NativeBridge.pinWidget(kind);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.get('widgetManualHint'))));
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: themeData.glassBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: themeData.glassBorder),
              ),
              child: Column(
                children: [
                  Text(icon, style: const TextStyle(fontSize: 26)),
                  const SizedBox(height: 4),
                  Text(label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: themeData.textPrimary)),
                ],
              ),
            ),
          ),
        );
    return Column(
      children: [
        Row(children: [
          btn('🕌', l10n.get('widgetPrayer'), 'prayer'),
          btn('📿', l10n.get('widgetOrb'), 'orb'),
          btn('💡', l10n.get('widgetReminder'), 'reminder'),
        ]),
        const SizedBox(height: 6),
        Text(
          l10n.get('widgetHint'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: themeData.textSecondary),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String icon;
  final AppThemeData themeData;
  const _Section({required this.title, required this.icon, required this.themeData});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Text(title,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: themeData.textPrimary)),
        ],
      );
}

class _Toggle extends StatelessWidget {
  final String icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final AppThemeData themeData;

  const _Toggle({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    required this.themeData,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: themeData.glassBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: themeData.glassBorder),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title,
                  style:
                      TextStyle(fontSize: 15, color: themeData.textPrimary)),
            ),
            Switch(
              value: value,
              activeColor: themeData.accentPrimary,
              onChanged: onChanged,
            ),
          ],
        ),
      );
}

class _WarningCard extends StatelessWidget {
  final AppThemeData themeData;
  final String text;
  final String action;
  final VoidCallback onTap;

  const _WarningCard({
    required this.themeData,
    required this.text,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.orange.withOpacity(0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.orange.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            const Text('⚠️', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text,
                  style:
                      TextStyle(fontSize: 12.5, color: themeData.textPrimary)),
            ),
            TextButton(onPressed: onTap, child: Text(action)),
          ],
        ),
      );
}

class _HeroButton extends StatelessWidget {
  final String icon;
  final String label;
  final VoidCallback onTap;
  final AppThemeData themeData;

  const _HeroButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.themeData,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: themeData.glassBg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: themeData.glassBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(icon, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: themeData.textPrimary)),
                ),
              ],
            ),
          ),
        ),
      );
}

class _DropRow<T> extends StatelessWidget {
  final String icon;
  final String title;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;
  final AppThemeData themeData;

  const _DropRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.themeData,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: themeData.glassBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: themeData.glassBorder),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title,
                  style: TextStyle(fontSize: 14, color: themeData.textPrimary)),
            ),
            Flexible(
              child: DropdownButton<T>(
                value: items.containsKey(value) ? value : items.keys.first,
                isExpanded: true,
                underline: const SizedBox(),
                dropdownColor: themeData.bgPrimary,
                style: TextStyle(color: themeData.textPrimary, fontSize: 13),
                items: items.entries
                    .map((e) => DropdownMenuItem<T>(
                        value: e.key,
                        child: Text(e.value, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      );
}

class _AdhanSection extends StatelessWidget {
  final AppThemeData themeData;
  const _AdhanSection({required this.themeData});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final t = themeData;
    final names = PrayerTimesCalculator.fivePrayerNamesAr;

    Future<void> pick(bool fajr) async {
      final chosen = await showAdhanPicker(
        context,
        themeData: t,
        currentId: fajr ? appState.fajrAdhanId : appState.adhanId,
        fajr: fajr,
      );
      if (chosen == null) return;
      if (fajr) {
        appState.setAdhan(fajrId: chosen);
      } else {
        appState.setAdhan(id: chosen, enabled: true);
      }
    }

    Widget box(Widget child) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: t.glassBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: t.glassBorder),
          ),
          child: child,
        );

    return Column(
      children: [
        box(Row(
          children: [
            const Text('🕌', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(
              child: Text('تشغيل الأذان عند دخول الوقت',
                  style: TextStyle(fontSize: 15, color: t.textPrimary)),
            ),
            Switch(
              value: appState.adhanEnabled,
              activeColor: t.accentPrimary,
              onChanged: (v) async {
                if (v && !await AdhanService.isAvailable(appState.adhanId)) {
                  await pick(false);
                } else {
                  appState.setAdhan(enabled: v);
                }
              },
            ),
          ],
        )),
        if (appState.adhanEnabled) ...[
          box(ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Text('🎙️', style: TextStyle(fontSize: 20)),
            title: Text('صوت الأذان', style: TextStyle(color: t.textPrimary)),
            subtitle: Text(AdhanService.nameOf(appState.adhanId),
                style: TextStyle(color: t.accentPrimary, fontFamily: 'Amiri')),
            trailing: const Icon(Icons.chevron_left_rounded),
            onTap: () => pick(false),
          )),
          box(ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Text('🌄', style: TextStyle(fontSize: 20)),
            title: Text('أذان الفجر', style: TextStyle(color: t.textPrimary)),
            subtitle: Text(
                appState.fajrAdhanId == 'same'
                    ? 'نفس الصوت'
                    : AdhanService.nameOf(appState.fajrAdhanId),
                style: TextStyle(color: t.accentPrimary, fontFamily: 'Amiri')),
            trailing: const Icon(Icons.chevron_left_rounded),
            onTap: () => pick(true),
          )),
          box(Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < 5; i++)
                  FilterChip(
                    label: Text(names[i]),
                    selected: appState.adhanPrayers[i],
                    onSelected: (_) => appState.setAdhan(togglePrayer: i),
                  ),
              ],
            ),
          )),
          box(Row(
            children: [
              const Text('🔉', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Text('إيقاف الأذان بزر الصوت',
                    style: TextStyle(fontSize: 14, color: t.textPrimary)),
              ),
              Switch(
                value: appState.adhanVolumeStop,
                activeColor: t.accentPrimary,
                onChanged: (v) => appState.setAdhan(volumeStop: v),
              ),
            ],
          )),
          box(Row(
            children: [
              const Text('📱', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Text('إيقاف الأذان بقلب الهاتف على وجهه',
                    style: TextStyle(fontSize: 14, color: t.textPrimary)),
              ),
              Switch(
                value: appState.adhanFlipStop,
                activeColor: t.accentPrimary,
                onChanged: (v) => appState.setAdhan(flipStop: v),
              ),
            ],
          )),
          FutureBuilder<String>(
            future: Future.delayed(const Duration(milliseconds: 400), NativeBridge.adhanStatus),
            builder: (ctx, snap) => (snap.data ?? '').isEmpty
                ? const SizedBox()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(snap.data!,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, height: 1.6, color: t.textSecondary)),
                  ),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final path = await AdhanService.pathOf(appState.adhanId);
                    await NativeBridge.previewAdhan(path);
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('تجربة الأذان'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: NativeBridge.stopAudio,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text('إيقاف'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}


// =============================================================================
/// Sound for the alert before prayer: spoken "اقتربت صلاة العصر" or a tone.
class _PreAlertSoundSection extends StatefulWidget {
  final AppThemeData themeData;
  const _PreAlertSoundSection({required this.themeData});

  @override
  State<_PreAlertSoundSection> createState() => _PreAlertSoundSectionState();
}

class _PreAlertSoundSectionState extends State<_PreAlertSoundSection>
    with WidgetsBindingObserver {
  static const _options = <List<String>>[
    ['recorded', '🎙️', 'صوت مسجّل: «اقتربت صلاة …»'],
    ['voice', '🗣️', 'نطق الموبايل الآلي'],
    ['chime_1', '🔔', 'جرس هادئ'],
    ['chime_2', '🎵', 'نغمتين ناعمين'],
    ['chime_3', '🎶', 'تلات نغمات طالعة'],
    ['chime_4', '🎐', 'أجراس الريح'],
    ['notification', '📳', 'صوت الإشعار العادي'],
  ];

  String _status = '';
  int _tts = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final st = await NativeBridge.preAlertStatus();
    final tts = await NativeBridge.ttsArabicStatus();
    if (mounted) setState(() {
      _status = st;
      _tts = tts;
    });
  }

  int _nextPrayerIndex() {
    // preview with the prayer that is coming next, so it sounds real
    final now = DateTime.now();
    final city = context.read<AppState>().city;
    final today = PrayerTimesCalculator.forDays(city, 1).first.fivePrayers;
    for (var i = 0; i < today.length; i++) {
      if (today[i].isAfter(now)) return i;
    }
    return 0;
  }

  Future<void> _preview(String sound) async {
    if (sound == 'notification') return;
    await NativeBridge.previewPreAlert(sound, _nextPrayerIndex());
    if (sound == 'voice') {
      Future.delayed(const Duration(seconds: 6), _refresh);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final t = widget.themeData;
    final current = appState.preSound;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: t.glassBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🔊 صوت التنبيه قبل الصلاة',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.bold, color: t.textPrimary)),
          const SizedBox(height: 4),
          for (final o in _options)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                appState.setPreSound(o[0]);
                _preview(o[0]);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(
                      current == o[0]
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: current == o[0] ? t.accentPrimary : t.textSecondary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(o[1], style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(o[2],
                          style: TextStyle(fontSize: 14, color: t.textPrimary)),
                    ),
                    if (o[0] != 'notification')
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.play_circle_outline_rounded,
                            color: t.accentPrimary),
                        onPressed: () => _preview(o[0]),
                      )
                    else
                      const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          if (current != 'notification') ...[
            Divider(color: t.glassBorder, height: 14),
            _extraRow(t, '🕋', 'الفجر: «الصلاة خير من النوم» من الحرم المكي',
                appState.fajrHaram, (v) => appState.setPreAlertExtras(fajrHaram: v),
                () => NativeBridge.previewPreAlert('fajr_haram', 0)),
            if (current == 'recorded')
              _extraRow(t, '🕌', 'يوم الجمعة: «اقتربت صلاة الجمعة» بدل الظهر', null, null,
                  () => NativeBridge.previewPreAlert('jumuah', 1)),
          ],
          if (current == 'voice' && _tts == 0) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Text('⚠️', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'الموبايل مفيهوش صوت نطق عربي، فهيرن جرس بداله. '
                      'نزّل «Google Text-to-Speech» واختار العربي من إعدادات النطق.',
                      style: TextStyle(fontSize: 12.5, color: t.textPrimary),
                    ),
                  ),
                  TextButton(
                    onPressed: NativeBridge.openTtsSettings,
                    child: const Text('الإعدادات'),
                  ),
                ],
              ),
            ),
          ],
          if (current != 'notification') ...[
            const SizedBox(height: 4),
            Text(
              'بيشتغل حتى لو الموبايل صامت • دوس زرار الصوت يوقفه'
              '${_status.isNotEmpty ? '\n$_status' : ''}',
              style: TextStyle(fontSize: 11.5, color: t.textSecondary, height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}

Widget _extraRow(AppThemeData t, String icon, String label, bool? value,
    ValueChanged<bool>? onChanged, VoidCallback onPlay) {
  return Row(
    children: [
      Text(icon, style: const TextStyle(fontSize: 18)),
      const SizedBox(width: 8),
      Expanded(
        child: Text(label, style: TextStyle(fontSize: 13.5, color: t.textPrimary)),
      ),
      IconButton(
        visualDensity: VisualDensity.compact,
        icon: Icon(Icons.play_circle_outline_rounded, color: t.accentPrimary),
        onPressed: onPlay,
      ),
      if (value != null)
        Switch(value: value, activeColor: t.accentPrimary, onChanged: onChanged)
      else
        const SizedBox(width: 8),
    ],
  );
}

/// 🌙 Qiyam al-Layl alarm at the start of the last third of the night.
class _QiyamToggle extends StatelessWidget {
  final AppThemeData themeData;
  const _QiyamToggle({required this.themeData});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final t = themeData;
    final days = PrayerTimesCalculator.forDays(appState.city, 2);
    final maghrib = days[0].fivePrayers[3];
    final fajr = days[1].fivePrayers[0];
    final start = fajr.subtract(Duration(milliseconds: fajr.difference(maghrib).inMilliseconds ~/ 3));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: t.glassBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.glassBorder),
      ),
      child: Row(
        children: [
          const Text('🌙', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تنبيه قيام الليل',
                    style: TextStyle(fontSize: 15, color: t.textPrimary)),
                Text('أول الثلث الأخير من الليل: ${PrayerTimesCalculator.formatTime(start)}',
                    style: TextStyle(fontSize: 11.5, color: t.textSecondary)),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.play_circle_outline_rounded, color: t.accentPrimary),
            onPressed: () => NativeBridge.previewPreAlert('qiyam', 0),
          ),
          Switch(
            value: appState.qiyam,
            activeColor: t.accentPrimary,
            onChanged: (v) => appState.setPreAlertExtras(qiyam: v),
          ),
        ],
      ),
    );
  }
}
