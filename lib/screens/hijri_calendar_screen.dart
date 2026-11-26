/// Hijri calendar (Umm al-Qura via Android ICU) with Islamic occasions,
/// day adjustment, and a link to the Ramadan timetable.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/native_bridge.dart';
import '../theme/app_themes.dart';
import 'ramadan_screen.dart';

const List<String> hijriMonthsAr = [
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
  'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
];

const List<String> gregMonthsAr = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

/// (month, day) -> occasion
const Map<String, String> hijriOccasions = {
  '1-1': 'رأس السنة الهجرية',
  '1-9': 'تاسوعاء (صيام)',
  '1-10': 'يوم عاشوراء (صيامه يكفّر سنة)',
  '3-12': 'ذكرى المولد النبوي',
  '7-27': 'ذكرى الإسراء والمعراج',
  '8-15': 'ليلة النصف من شعبان',
  '9-1': 'أول أيام رمضان',
  '9-21': 'بداية العشر الأواخر',
  '9-27': 'ليلة ٢٧ (تُرجى فيها ليلة القدر)',
  '10-1': 'عيد الفطر المبارك',
  '12-1': 'بداية العشر من ذي الحجة',
  '12-8': 'يوم التروية',
  '12-9': 'يوم عرفة (صيامه يكفّر سنتين)',
  '12-10': 'عيد الأضحى المبارك',
  '12-11': 'أيام التشريق',
  '12-12': 'أيام التشريق',
  '12-13': 'أيام التشريق',
};

String hijriLabel(List<int> h) => '${h[2]} ${hijriMonthsAr[h[1] - 1]} ${h[0]} هـ';

class HijriCalendarScreen extends StatefulWidget {
  const HijriCalendarScreen({super.key});

  @override
  State<HijriCalendarScreen> createState() => _HijriCalendarScreenState();
}

class _HijriCalendarScreenState extends State<HijriCalendarScreen> {
  int? _year;
  int? _month;
  List<int>? _today;
  int _length = 30;
  DateTime? _start;
  int _adjustLoaded = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final adj = context.read<AppState>().hijriAdjust;
    final t = await NativeBridge.hijriOf(DateTime.now(), adj);
    if (t == null || !mounted) return;
    _today = t;
    _year = t[0];
    _month = t[1];
    await _load();
  }

  Future<void> _load() async {
    final adj = context.read<AppState>().hijriAdjust;
    _adjustLoaded = adj;
    final m = await NativeBridge.hijriMonth(_year!, _month!, adj);
    if (m == null || !mounted) return;
    setState(() {
      _length = m['length'] as int;
      _start = m['start'] as DateTime;
    });
  }

  void _shift(int delta) {
    var m = _month! + delta;
    var y = _year!;
    if (m < 1) {
      m = 12;
      y--;
    } else if (m > 12) {
      m = 1;
      y++;
    }
    setState(() {
      _month = m;
      _year = y;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final t = AppThemes.getThemeData(appState.currentTheme);
    if (_year != null && appState.hijriAdjust != _adjustLoaded) {
      // adjustment changed -> reload
      WidgetsBinding.instance.addPostFrameCallback((_) => _init());
    }

    return Scaffold(
      backgroundColor: t.bgPrimary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: t.textPrimary,
        centerTitle: true,
        title: const Text('📅 التقويم الهجري',
            style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        top: false,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: _start == null
              ? Center(
                  child: Text('جارِ التحميل...',
                      style: TextStyle(color: t.textSecondary)))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  children: [
                    if (_today != null)
                      Center(
                        child: Text(
                          'اليوم: ${hijriLabel(_today!)}',
                          style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: t.accentPrimary),
                        ),
                      ),
                    const SizedBox(height: 8),
                    _header(t),
                    const SizedBox(height: 8),
                    _grid(t),
                    const SizedBox(height: 12),
                    ..._occasionsList(t),
                    const SizedBox(height: 12),
                    _adjustRow(appState, t),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const RamadanScreen())),
                      icon: const Text('🌙'),
                      label: const Text('إمساكية رمضان'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        backgroundColor: t.accentPrimary,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _header(AppThemeData t) {
    final end = _start!.add(Duration(days: _length - 1));
    final greg = _start!.month == end.month
        ? '${gregMonthsAr[_start!.month - 1]} ${_start!.year}'
        : '${gregMonthsAr[_start!.month - 1]} - ${gregMonthsAr[end.month - 1]} ${end.year}';
    return Row(
      children: [
        IconButton(
            onPressed: () => _shift(-1),
            icon: Icon(Icons.chevron_right_rounded, color: t.textPrimary)),
        Expanded(
          child: Column(
            children: [
              Text('${hijriMonthsAr[_month! - 1]} $_year هـ',
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: t.textPrimary)),
              Text(greg, style: TextStyle(fontSize: 12, color: t.textSecondary)),
            ],
          ),
        ),
        IconButton(
            onPressed: () => _shift(1),
            icon: Icon(Icons.chevron_left_rounded, color: t.textPrimary)),
      ],
    );
  }

  Widget _grid(AppThemeData t) {
    const week = ['سبت', 'أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة'];
    // DateTime.weekday: Mon=1..Sun=7 ; our first column = Saturday
    final lead = (_start!.weekday + 1) % 7; // Sat->0, Sun->1, ... Fri->6
    final cells = <Widget>[
      for (final w in week)
        Center(
            child: Text(w,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: t.textSecondary))),
      for (var i = 0; i < lead; i++) const SizedBox(),
    ];
    final now = DateTime.now();
    for (var d = 1; d <= _length; d++) {
      final g = _start!.add(Duration(days: d - 1));
      final isToday = g.year == now.year && g.month == now.month && g.day == now.day;
      final occasion = hijriOccasions['$_month-$d'];
      final whiteDay = d >= 13 && d <= 15;
      cells.add(Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isToday
              ? t.accentPrimary
              : occasion != null
                  ? t.accentSecondary.withOpacity(0.18)
                  : t.glassBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: whiteDay ? t.accentPrimary.withOpacity(0.5) : t.glassBorder),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$d',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isToday ? Colors.white : t.textPrimary)),
            Text('${g.day}/${g.month}',
                style: TextStyle(
                    fontSize: 9,
                    color: isToday ? Colors.white70 : t.textSecondary)),
          ],
        ),
      ));
    }
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 0.9,
      children: cells,
    );
  }

  List<Widget> _occasionsList(AppThemeData t) {
    final list = <Widget>[];
    for (var d = 1; d <= _length; d++) {
      final o = hijriOccasions['$_month-$d'];
      if (o == null) continue;
      final g = _start!.add(Duration(days: d - 1));
      list.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Text('🔸 $d ${hijriMonthsAr[_month! - 1]}',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: t.textPrimary)),
            const SizedBox(width: 8),
            Expanded(
                child: Text(o, style: TextStyle(color: t.textSecondary))),
            Text('${g.day} ${gregMonthsAr[g.month - 1]}',
                style: TextStyle(fontSize: 12, color: t.textSecondary)),
          ],
        ),
      ));
    }
    list.add(Text('⚪ الأيام البيض ١٣-١٤-١٥ من كل شهر: يُستحب صيامها',
        style: TextStyle(fontSize: 12, color: t.textSecondary)));
    return list;
  }

  Widget _adjustRow(AppState appState, AppThemeData t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: t.glassBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: t.glassBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'تعديل التاريخ الهجري\n(إذا اختلف إعلان بلدك عن تقويم أم القرى)',
                style: TextStyle(fontSize: 12.5, color: t.textPrimary),
              ),
            ),
            DropdownButton<int>(
              value: appState.hijriAdjust,
              underline: const SizedBox(),
              dropdownColor: t.bgPrimary,
              style: TextStyle(color: t.textPrimary),
              items: const [
                DropdownMenuItem(value: -2, child: Text('-٢ يوم')),
                DropdownMenuItem(value: -1, child: Text('-١ يوم')),
                DropdownMenuItem(value: 0, child: Text('بدون')),
                DropdownMenuItem(value: 1, child: Text('+١ يوم')),
                DropdownMenuItem(value: 2, child: Text('+٢ يوم')),
              ],
              onChanged: (v) => appState.setHijriAdjust(v ?? 0),
            ),
          ],
        ),
      );
}
