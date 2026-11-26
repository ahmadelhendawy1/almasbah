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
                const SizedBox(height: 8),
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

  void _pickCity(BuildContext context, AppState appState,
      AppThemeData themeData, AppLocalizations l10n) {
    showModalBottomSheet(
      context: context,
      backgroundColor: themeData.bgPrimary,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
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
            Expanded(
              child: ListView(
                controller: scroll,
                children: PrayerTimesCalculator.cities.map((c) {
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
                }).toList(),
              ),
            ),
          ],
        ),
      ),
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
