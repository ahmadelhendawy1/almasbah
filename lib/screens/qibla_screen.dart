/// Qibla Screen
/// Compass pointing to the Kaaba from the selected / GPS location.
/// Heading comes from the phone sensors (true north, declination-corrected).
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/prayer_times.dart';
import '../theme/app_themes.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> with WidgetsBindingObserver {
  static const EventChannel _heading = EventChannel('al_masbah/heading');
  StreamSubscription? _sub;
  double? _headingDeg;
  int _accuracy = 2;
  String? _error;
  bool _wasAligned = false;
  bool _locating = false;
  String? _gpsMessage;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // came back from the location settings screen -> try GPS again
    if (state == AppLifecycleState.resumed && _gpsMessage != null && !_locating) {
      _refreshGps();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _listen();
      // Qibla needs the exact position: if the location is a chosen city,
      // ask GPS automatically.
      if (context.read<AppState>().cityKey != 'gps') _refreshGps();
    });
  }

  Future<void> _refreshGps() async {
    setState(() {
      _locating = true;
      _gpsMessage = null;
    });
    final err = await context.read<AppState>().useGpsLocation();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _gpsMessage = err;
    });
    if (err == null) _listen(); // restart with the new coordinates (declination)
  }

  void _listen() {
    final city = context.read<AppState>().city;
    _sub?.cancel();
    _sub = _heading
        .receiveBroadcastStream({'lat': city.lat, 'lng': city.lng}).listen(
      (event) {
        if (!mounted) return;
        final m = Map<String, dynamic>.from(event as Map);
        setState(() {
          _headingDeg = (m['heading'] as num).toDouble();
          _accuracy = (m['accuracy'] as num).toInt();
          _error = null;
        });
      },
      onError: (e) {
        if (!mounted) return;
        setState(() => _error = 'هذا الجهاز لا يحتوي على حسّاس بوصلة');
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final themeData = AppThemes.getThemeData(appState.currentTheme);
    final city = appState.city;
    final qibla = PrayerTimesCalculator.qiblaBearing(city.lat, city.lng);
    final distance = PrayerTimesCalculator.distanceToKaabaKm(city.lat, city.lng);

    double? diff;
    if (_headingDeg != null) {
      diff = (qibla - _headingDeg! + 540) % 360 - 180; // -180..180
    }
    final aligned = diff != null && diff.abs() <= 3;
    if (aligned && !_wasAligned && appState.vibrationEnabled) {
      HapticFeedback.mediumImpact();
    }
    _wasAligned = aligned;

    final needsCalibration = _headingDeg != null && _accuracy <= 1;

    return Scaffold(
      backgroundColor: themeData.bgPrimary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: themeData.textPrimary,
        centerTitle: true,
        title: const Text('🧭 اتجاه القبلة',
            style: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        top: false,
        child: Directionality(
        textDirection: TextDirection.rtl,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      _locating
                          ? '📍 جارِ تحديد موقعك بالـ GPS...'
                          : '📍 ${city.nameAr}',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: themeData.textSecondary, fontSize: 13),
                    ),
                  ),
                  if (!_locating)
                    TextButton.icon(
                      onPressed: _refreshGps,
                      icon: const Icon(Icons.my_location_rounded, size: 18),
                      label: const Text('تحديث الموقع'),
                    ),
                ],
              ),
              if (_gpsMessage != null)
                Text(
                  '$_gpsMessage\nمؤقتًا: يتم استخدام ${city.nameAr}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Colors.orange),
                ),
              const SizedBox(height: 12),

              // --------------- status
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: aligned
                      ? themeData.successColor
                      : themeData.accentPrimary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _error ??
                      (_headingDeg == null
                          ? 'جارِ قراءة البوصلة...'
                          : aligned
                              ? '✓ أنت متجه إلى القبلة'
                              : diff! > 0
                                  ? 'لفّ يمينًا ${diff.abs().round()}°'
                                  : 'لفّ يسارًا ${diff.abs().round()}°'),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: aligned ? Colors.white : themeData.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // --------------- compass
              LayoutBuilder(builder: (context, c) {
                final size = math.min(c.maxWidth, 320.0);
                return SizedBox(
                  width: size,
                  height: size + 24,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      // fixed pointer = where the phone is facing
                      Icon(Icons.arrow_drop_down_rounded,
                          size: 48,
                          color: aligned
                              ? themeData.successColor
                              : themeData.accentPrimary),
                      Positioned(
                        top: 24,
                        child: CustomPaint(
                            size: Size(size, size),
                            painter: _DialPainter(
                              heading: _headingDeg ?? 0,
                              qibla: qibla,
                              ring: themeData.glassBorder,
                              text: themeData.textPrimary,
                              accent: aligned
                                  ? themeData.successColor
                                  : themeData.accentPrimary,
                              bg: themeData.glassBg,
                            ),
                          ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 16),

              // --------------- numbers
              Row(
                children: [
                  _info(themeData, 'زاوية القبلة', '${qibla.toStringAsFixed(1)}°',
                      'من الشمال الحقيقي'),
                  const SizedBox(width: 8),
                  _info(themeData, 'المسافة إلى مكة',
                      '${distance.round()} كم', 'خط مستقيم'),
                  const SizedBox(width: 8),
                  _info(
                      themeData,
                      'اتجاه الهاتف',
                      _headingDeg == null ? '--' : '${_headingDeg!.round()}°',
                      'من الشمال'),
                  const SizedBox(width: 8),
                  _info(
                      themeData,
                      'دقة البوصلة',
                      ['ضعيفة جدًا', 'ضعيفة', 'متوسطة', 'عالية'][
                          _accuracy.clamp(0, 3)],
                      needsCalibration ? 'تحتاج معايرة' : 'جيدة'),
                ],
              ),
              const SizedBox(height: 14),

              // --------------- calibration
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: needsCalibration
                      ? Colors.orange.withOpacity(0.14)
                      : themeData.glassBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: needsCalibration
                          ? Colors.orange
                          : themeData.glassBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      needsCalibration
                          ? '⚠️ البوصلة تحتاج معايرة'
                          : '♾️ معايرة البوصلة',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: themeData.textPrimary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '• حرّك الهاتف في الهواء على شكل رقم 8 ثلاث مرات\n'
                      '• امسك الهاتف أفقيًا (مسطحًا) أثناء القراءة\n'
                      '• ابتعد عن الحديد والمغناطيس والأجهزة الكهربائية وجراب المغناطيس\n'
                      '• القراءة الأدق في مكان مفتوح، والموقع بالـ GPS أدق من اختيار المدينة',
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.7,
                          color: themeData.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _info(AppThemeData t, String title, String value, String sub) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: t.glassBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: t.glassBorder),
          ),
          child: Column(
            children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: t.textSecondary)),
              const SizedBox(height: 4),
              Text(value,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: t.textPrimary)),
              Text(sub,
                  style: TextStyle(fontSize: 10, color: t.textSecondary)),
            ],
          ),
        ),
      );
}

class _DialPainter extends CustomPainter {
  final double heading; // where the phone points (deg from true north)
  final double qibla;
  final Color ring;
  final Color text;
  final Color accent;
  final Color bg;

  _DialPainter({
    required this.heading,
    required this.qibla,
    required this.ring,
    required this.text,
    required this.accent,
    required this.bg,
  });

  void _label(Canvas canvas, String s, Offset at, double size, Color color,
      {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
            fontSize: size,
            color: color,
            fontWeight: bold ? FontWeight.bold : FontWeight.w500),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 4;

    canvas.drawCircle(c, r, Paint()..color = bg);
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);

    double scr(num bearing) => (bearing - heading - 90) * math.pi / 180;

    // ticks
    for (var d = 0; d < 360; d += 5) {
      final a = scr(d);
      final len = d % 30 == 0 ? 14.0 : 6.0;
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (r - 4);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * (r - 4 - len);
      canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = text.withOpacity(d % 30 == 0 ? 0.7 : 0.3)
            ..strokeWidth = d % 30 == 0 ? 2 : 1);
    }

    // degree numbers (always upright)
    for (var d = 30; d < 360; d += 30) {
      if (d % 90 == 0) continue;
      final a = scr(d);
      _label(canvas, '$d', c + Offset(math.cos(a), math.sin(a)) * (r - 30), 11,
          text.withOpacity(0.6));
    }

    // cardinal points (always upright)
    const names = {0: 'شمال', 90: 'شرق', 180: 'جنوب', 270: 'غرب'};
    names.forEach((deg, s) {
      final a = scr(deg);
      _label(canvas, s, c + Offset(math.cos(a), math.sin(a)) * (r - 34), 15,
          deg == 0 ? Colors.redAccent : text,
          bold: true);
    });

    // qibla line + kaaba
    final qa = scr(qibla);
    final tip = c + Offset(math.cos(qa), math.sin(qa)) * (r - 58);
    canvas.drawLine(
        c,
        tip,
        Paint()
          ..color = accent
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(c, 9, Paint()..color = accent);
    _label(canvas, '🕋', c + Offset(math.cos(qa), math.sin(qa)) * (r - 40), 30,
        text);
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.heading != heading ||
      old.qibla != qibla || old.accent != accent || old.bg != bg;
}
