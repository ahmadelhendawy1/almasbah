/// Ramadan timetable (إمساكية رمضان) for the selected location:
/// imsak, fajr, dhuhr, asr, maghrib (iftar), isha for all days of Ramadan,
/// with a live countdown to iftar / suhoor during Ramadan.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/native_bridge.dart';
import '../services/prayer_times.dart';
import '../theme/app_themes.dart';
import 'hijri_calendar_screen.dart';

class RamadanScreen extends StatefulWidget {
  const RamadanScreen({super.key});

  @override
  State<RamadanScreen> createState() => _RamadanScreenState();
}

class _RamadanScreenState extends State<RamadanScreen> {
  int? _year;
  DateTime? _start;
  int _length = 30;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final adj = context.read<AppState>().hijriAdjust;
    final today = await NativeBridge.hijriOf(DateTime.now(), adj);
    if (today == null) return;
    // current Ramadan if we are before/inside it, otherwise next year's
    final year = today[1] <= 9 ? today[0] : today[0] + 1;
    final m = await NativeBridge.hijriMonth(year, 9, adj);
    if (m == null || !mounted) return;
    setState(() {
      _year = year;
      _length = m['length'] as int;
      _start = m['start'] as DateTime;
    });
  }

  String _fmt(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${t.minute.toString().padLeft(2, '0')}';
  }

  String _countdown(Duration d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final t = AppThemes.getThemeData(appState.currentTheme);
    final city = appState.city;

    return Scaffold(
      backgroundColor: t.bgPrimary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: t.textPrimary,
        centerTitle: true,
        title: Text(
          _year == null ? '🌙 إمساكية رمضان' : '🌙 إمساكية رمضان $_year هـ',
          style: const TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: _start == null
              ? Center(child: Text('جارِ التحميل...', style: TextStyle(color: t.textSecondary)))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 24),
                  children: [
                    Center(
                      child: Text('📍 ${city.nameAr}',
                          style: TextStyle(color: t.textSecondary, fontSize: 13)),
                    ),
                    const SizedBox(height: 8),
                    _hero(t, city),
                    const SizedBox(height: 12),
                    _table(t, city),
                    const SizedBox(height: 12),
                    _duas(t),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _hero(AppThemeData t, City city) {
    final now = DateTime.now();
    final end = _start!.add(Duration(days: _length));
    String title;
    String sub;
    if (now.isBefore(_start!)) {
      final days = _start!.difference(DateTime(now.year, now.month, now.day)).inDays;
      title = 'باقي $days يومًا على رمضان';
      sub = 'أول أيام رمضان: ${_start!.day} ${gregMonthsAr[_start!.month - 1]} ${_start!.year} (تقريبي حسب رؤية الهلال)';
    } else if (now.isBefore(end)) {
      final dayNo = DateTime(now.year, now.month, now.day).difference(_start!).inDays + 1;
      final today = PrayerTimesCalculator.calculate(now, city);
      if (now.isBefore(today.maghrib) && now.isAfter(today.fajr)) {
        title = 'باقي على الإفطار ${_countdown(today.maghrib.difference(now))}';
      } else {
        final tomorrow = PrayerTimesCalculator.calculate(now.add(const Duration(days: 1)), city);
        final fajr = now.isBefore(today.fajr) ? today.fajr : tomorrow.fajr;
        title = 'باقي على الإمساك ${_countdown(fajr.subtract(const Duration(minutes: 10)).difference(now))}';
      }
      sub = 'اليوم $dayNo من رمضان';
    } else {
      title = 'تقبّل الله منا ومنكم';
      sub = '';
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [t.accentPrimary, t.accentSecondary]),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          const Text('🌙', style: TextStyle(fontSize: 34)),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          if (sub.isNotEmpty)
            Text(sub,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12.5)),
        ],
      ),
    );
  }

  Widget _table(AppThemeData t, City city) {
    const heads = ['اليوم', 'التاريخ', 'الإمساك', 'الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
    final now = DateTime.now();
    TableRow row(List<String> cells, {bool head = false, bool today = false, bool odd = false}) =>
        TableRow(
          decoration: BoxDecoration(
            color: head
                ? t.accentPrimary
                : today
                    ? t.accentPrimary.withOpacity(0.25)
                    : odd
                        ? t.glassBg
                        : Colors.transparent,
          ),
          children: [
            for (var i = 0; i < cells.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 1),
                child: Text(
                  cells[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: head ? 10.5 : 11,
                    fontWeight: head || today || i == 6 ? FontWeight.bold : FontWeight.normal,
                    color: head
                        ? Colors.white
                        : i == 6 || i == 2
                            ? t.accentPrimary
                            : t.textPrimary,
                  ),
                ),
              ),
          ],
        );

    final rows = <TableRow>[row(heads, head: true)];
    for (var d = 0; d < _length; d++) {
      final date = _start!.add(Duration(days: d));
      final p = PrayerTimesCalculator.calculate(date, city);
      final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
      rows.add(row([
        '${d + 1}',
        '${date.day}/${date.month}',
        _fmt(p.fajr.subtract(const Duration(minutes: 10))),
        _fmt(p.fajr),
        _fmt(p.dhuhr),
        _fmt(p.asr),
        _fmt(p.maghrib),
        _fmt(p.isha),
      ], today: isToday, odd: d.isOdd));
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Table(
        columnWidths: const {0: FlexColumnWidth(0.7), 1: FlexColumnWidth(1.0)},
        border: TableBorder.all(color: t.glassBorder, width: 0.5),
        children: rows,
      ),
    );
  }

  Widget _duas(AppThemeData t) {
    const items = [
      ['دعاء الإفطار', 'ذَهَبَ الظَّمَأُ، وَابْتَلَّتِ الْعُرُوقُ، وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ', 'رواه أبو داود - حسن'],
      ['فضل السحور', '«تَسَحَّرُوا فَإِنَّ فِي السَّحُورِ بَرَكَةً»', 'متفق عليه'],
      ['دعاء ليلة القدر', 'اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي', 'رواه الترمذي - صحيح'],
      ['فضل الصيام', '«مَنْ صَامَ رَمَضَانَ إِيمَانًا وَاحْتِسَابًا غُفِرَ لَهُ مَا تَقَدَّمَ مِنْ ذَنْبِهِ»', 'متفق عليه'],
    ];
    return Column(
      children: [
        for (final it in items)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: t.glassBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.glassBorder),
            ),
            child: Column(
              children: [
                Text(it[0], style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: t.accentSecondary)),
                const SizedBox(height: 4),
                Text(it[1],
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: 'Amiri', fontSize: 17, height: 1.6, color: t.textPrimary)),
                Text(it[2], style: TextStyle(fontSize: 10.5, color: t.textSecondary)),
              ],
            ),
          ),
        Text('الإمساك = الفجر - ١٠ دقائق (احتياطًا). بداية رمضان الفعلية بإعلان رؤية الهلال في بلدك.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: t.textSecondary)),
      ],
    );
  }
}
