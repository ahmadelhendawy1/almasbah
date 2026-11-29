/// 📖 Mushaf: the Madinah Mushaf (Hafs, 604 pages) as page images.
/// Tab view = continue reading / bookmark / surah & juz index / offline download.
/// Reader = full-screen right-to-left page turning, cream paper or night mode.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mushaf_meta.dart';
import '../providers/app_state.dart';
import '../services/mushaf_service.dart';
import '../theme/app_themes.dart';

const Color _cream = Color(0xFFFFF8E2);
const String _kLast = 'mushafLastPage';
const String _kMark = 'mushafBookmark';
const String _kNight = 'mushafNight';

String _arNum(int n) {
  const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((c) => d[int.parse(c)]).join();
}

// =============================================================================
class MushafScreen extends StatefulWidget {
  const MushafScreen({super.key});

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  int _last = 1;
  int? _mark;
  int _downloaded = 0;
  bool _downloading = false;
  bool _cancel = false;
  int _progress = 0;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final n = await MushafService.downloadedCount();
    if (!mounted) return;
    setState(() {
      _last = p.getInt(_kLast) ?? 1;
      _mark = p.getInt(_kMark);
      _downloaded = n;
    });
  }

  Future<void> _open(int page) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MushafReader(initialPage: page)),
    );
    _load();
  }

  Future<void> _downloadAll() async {
    setState(() {
      _downloading = true;
      _cancel = false;
      _progress = _downloaded;
    });
    final failed = await MushafService.downloadAll(
      onProgress: (done, total) {
        if (mounted) setState(() => _progress = done);
      },
      isCancelled: () => _cancel,
    );
    if (!mounted) return;
    setState(() => _downloading = false);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(failed == 0
          ? '✅ تم تحميل المصحف كاملًا — يعمل الآن بدون إنترنت'
          : 'تعذّر تحميل $failed صفحة، تأكد من الإنترنت وأعد المحاولة'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final t = AppThemes.getThemeData(appState.currentTheme);
    final complete = _downloaded >= MushafService.pageCount;

    final surahs = <int>[
      for (var i = 0; i < 114; i++)
        if (_query.isEmpty || surahNamesAr[i].contains(_query) || '${i + 1}' == _query) i
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
            12, 12, 12, MediaQuery.of(context).padding.bottom + 16),
        children: [
          // ---- continue reading
          GestureDetector(
            onTap: () => _open(_last),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [t.accentPrimary, t.accentSecondary]),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                      color: t.accentPrimary.withOpacity(0.3),
                      blurRadius: 18,
                      offset: const Offset(0, 8)),
                ],
              ),
              child: Row(
                children: [
                  const Text('📖', style: TextStyle(fontSize: 40)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('متابعة القراءة',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 13)),
                        Text(
                          'سورة ${surahNamesAr[surahOfPage(_last) - 1]}',
                          style: const TextStyle(
                              fontFamily: 'Amiri',
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'صفحة ${_arNum(_last)} • الجزء ${_arNum(juzOfPage(_last))}',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_left_rounded,
                      color: Colors.white, size: 32),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              if (_mark != null)
                Expanded(
                  child: _chip(t, '🔖', 'العلامة: صفحة ${_arNum(_mark!)}',
                      () => _open(_mark!)),
                ),
              if (_mark != null) const SizedBox(width: 8),
              Expanded(
                child: _chip(t, '🔢', 'اذهب لصفحة', () async {
                  final p = await _askPage(context);
                  if (p != null) _open(p);
                }),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // ---- offline download
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: t.glassBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: t.glassBorder),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(complete ? '✅' : '⬇️', style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        complete
                            ? 'المصحف محمّل كاملًا ويعمل بدون إنترنت'
                            : _downloading
                                ? 'جارِ التحميل: ${_arNum(_progress)} / ٦٠٤'
                                : 'محمّل ${_arNum(_downloaded)} من ٦٠٤ صفحة (≈٧٥ ميجا للكل)',
                        style: TextStyle(fontSize: 13.5, color: t.textPrimary),
                      ),
                    ),
                    if (!complete)
                      TextButton(
                        onPressed: _downloading
                            ? () => setState(() => _cancel = true)
                            : _downloadAll,
                        child: Text(_downloading ? 'إيقاف' : 'تحميل الكل'),
                      ),
                  ],
                ),
                if (_downloading)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: LinearProgressIndicator(
                      value: _progress / MushafService.pageCount,
                      color: t.accentPrimary,
                      backgroundColor: t.textSecondary.withOpacity(0.15),
                    ),
                  ),
                if (!complete && !_downloading)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'أو اقرأ مباشرة: كل صفحة تُحمَّل عند فتحها وتبقى محفوظة',
                      style: TextStyle(fontSize: 11.5, color: t.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---- juz grid
          Text('الأجزاء',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 16, color: t.textPrimary)),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 6,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: [
              for (var j = 0; j < 30; j++)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _open(juzStartPage[j]),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: juzOfPage(_last) == j + 1
                          ? t.accentPrimary.withOpacity(0.2)
                          : t.glassBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: t.glassBorder),
                    ),
                    child: Text(_arNum(j + 1),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: t.textPrimary)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // ---- surah index
          Text('السور',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 16, color: t.textPrimary)),
          const SizedBox(height: 8),
          TextField(
            onChanged: (v) => setState(() => _query = v.trim()),
            style: TextStyle(color: t.textPrimary),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: t.glassBg,
              prefixIcon: Icon(Icons.search_rounded, color: t.textSecondary),
              hintText: 'ابحث عن سورة...',
              hintStyle: TextStyle(color: t.textSecondary),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 6),
          for (final i in surahs)
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: CircleAvatar(
                radius: 17,
                backgroundColor: t.accentPrimary.withOpacity(0.12),
                child: Text(_arNum(i + 1),
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: t.accentPrimary)),
              ),
              title: Text('سورة ${surahNamesAr[i]}',
                  style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: t.textPrimary)),
              trailing: Text('ص ${_arNum(surahStartPage[i])}',
                  style: TextStyle(fontSize: 12.5, color: t.textSecondary)),
              onTap: () => _open(surahStartPage[i]),
            ),
        ],
      ),
    );
  }

  Widget _chip(AppThemeData t, String icon, String label, VoidCallback onTap) =>
      Material(
        color: t.glassBg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.glassBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(icon, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontWeight: FontWeight.bold, color: t.textPrimary)),
                ),
              ],
            ),
          ),
        ),
      );
}

Future<int?> _askPage(BuildContext context) async {
  final c = TextEditingController();
  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('اذهب إلى صفحة', textAlign: TextAlign.center),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        decoration: const InputDecoration(hintText: '١ - ٦٠٤'),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () {
            final western = c.text.replaceAllMapped(
                RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x0660}');
            final p = int.tryParse(western.trim());
            if (p != null && p >= 1 && p <= 604) Navigator.pop(ctx, p);
          },
          child: const Text('اذهب'),
        ),
      ],
    ),
  );
}

// =============================================================================
class MushafReader extends StatefulWidget {
  final int initialPage;
  const MushafReader({super.key, required this.initialPage});

  @override
  State<MushafReader> createState() => _MushafReaderState();
}

class _MushafReaderState extends State<MushafReader> {
  late final PageController _controller =
      PageController(initialPage: widget.initialPage - 1);
  late int _page = widget.initialPage;
  bool _chrome = true;
  bool _night = false;
  int? _mark;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _night = p.getBool(_kNight) ?? false;
        _mark = p.getInt(_kMark);
      });
    });
    _prefetch(_page);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _controller.dispose();
    super.dispose();
  }

  void _prefetch(int page) {
    for (final p in [page + 1, page + 2, page - 1]) {
      if (p >= 1 && p <= 604) MushafService.ensure(p);
    }
  }

  Future<void> _onPage(int index) async {
    final page = index + 1;
    setState(() => _page = page);
    _prefetch(page);
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kLast, page);
  }

  Future<void> _toggleMark() async {
    final p = await SharedPreferences.getInstance();
    if (_mark == _page) {
      await p.remove(_kMark);
      setState(() => _mark = null);
    } else {
      await p.setInt(_kMark, _page);
      setState(() => _mark = _page);
    }
  }

  Future<void> _toggleNight() async {
    final p = await SharedPreferences.getInstance();
    setState(() => _night = !_night);
    await p.setBool(_kNight, _night);
  }

  void _jump(int page) => _controller.jumpToPage(page - 1);

  @override
  Widget build(BuildContext context) {
    final bg = _night ? Colors.black : _cream;
    final fg = _night ? const Color(0xFFE8DFC8) : const Color(0xFF3B2F1E);
    final surah = surahNamesAr[surahOfPage(_page) - 1];

    return Scaffold(
      backgroundColor: bg,
      body: Directionality(
        textDirection: TextDirection.rtl, // next page = swipe to the right, like a real Mushaf
        child: Stack(
          children: [
            GestureDetector(
              onTap: () => setState(() => _chrome = !_chrome),
              child: PageView.builder(
                controller: _controller,
                itemCount: MushafService.pageCount,
                onPageChanged: _onPage,
                itemBuilder: (ctx, i) => _MushafPage(page: i + 1, night: _night),
              ),
            ),

            // ---- top bar
            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              top: _chrome ? 0 : -110,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                    8, MediaQuery.of(context).padding.top + 4, 8, 6),
                color: bg.withOpacity(0.94),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(Icons.arrow_forward_rounded, color: fg),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text('سورة $surah',
                              style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: fg)),
                          Text('الجزء ${_arNum(juzOfPage(_page))}',
                              style: TextStyle(fontSize: 12, color: fg.withOpacity(0.7))),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                          _mark == _page
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: _mark == _page ? Colors.redAccent : fg),
                      onPressed: _toggleMark,
                    ),
                    IconButton(
                      icon: Icon(
                          _night ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                          color: fg),
                      onPressed: _toggleNight,
                    ),
                  ],
                ),
              ),
            ),

            // ---- bottom bar
            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              bottom: _chrome ? 0 : -110,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                    12, 6, 12, MediaQuery.of(context).padding.bottom + 8),
                color: bg.withOpacity(0.94),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => _showIndex(context, fg, bg),
                      icon: Icon(Icons.menu_book_rounded, color: fg),
                      label: Text('الفهرس', style: TextStyle(color: fg)),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () async {
                        final p = await _askPage(context);
                        if (p != null) _jump(p);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          border: Border.all(color: fg.withOpacity(0.4)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('صفحة ${_arNum(_page)}',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, color: fg)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showIndex(BuildContext context, Color fg, Color bg) {
    showModalBottomSheet(
      context: context,
      backgroundColor: bg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => DefaultTabController(
        length: 2,
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.75,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              children: [
                TabBar(
                  labelColor: fg,
                  unselectedLabelColor: fg.withOpacity(0.5),
                  indicatorColor: fg,
                  tabs: const [Tab(text: 'السور'), Tab(text: 'الأجزاء')],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      ListView.builder(
                        itemCount: 114,
                        itemBuilder: (c, i) => ListTile(
                          selected: surahOfPage(_page) == i + 1,
                          leading: Text(_arNum(i + 1), style: TextStyle(color: fg)),
                          title: Text('سورة ${surahNamesAr[i]}',
                              style: TextStyle(
                                  fontFamily: 'Amiri', fontSize: 18, color: fg)),
                          trailing: Text('ص ${_arNum(surahStartPage[i])}',
                              style: TextStyle(color: fg.withOpacity(0.6))),
                          onTap: () {
                            Navigator.pop(ctx);
                            _jump(surahStartPage[i]);
                          },
                        ),
                      ),
                      ListView.builder(
                        itemCount: 30,
                        itemBuilder: (c, j) => ListTile(
                          selected: juzOfPage(_page) == j + 1,
                          title: Text('الجزء ${_arNum(j + 1)}',
                              style: TextStyle(fontSize: 16, color: fg)),
                          subtitle: Text(
                              'سورة ${surahNamesAr[surahOfPage(juzStartPage[j]) - 1]}',
                              style: TextStyle(color: fg.withOpacity(0.6))),
                          trailing: Text('ص ${_arNum(juzStartPage[j])}',
                              style: TextStyle(color: fg.withOpacity(0.6))),
                          onTap: () {
                            Navigator.pop(ctx);
                            _jump(juzStartPage[j]);
                          },
                        ),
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
}

// =============================================================================
class _MushafPage extends StatefulWidget {
  final int page;
  final bool night;
  const _MushafPage({required this.page, required this.night});

  @override
  State<_MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<_MushafPage> {
  File? _file;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    final f = await MushafService.ensure(widget.page);
    if (!mounted) return;
    setState(() {
      _file = f;
      _failed = f == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.night ? const Color(0xFFE8DFC8) : const Color(0xFF3B2F1E);
    if (_file == null) {
      return Center(
        child: _failed
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wifi_off_rounded, color: fg, size: 40),
                  const SizedBox(height: 8),
                  Text('الصفحة غير محمّلة بعد — تحتاج إنترنت مرة واحدة',
                      style: TextStyle(color: fg)),
                  TextButton(onPressed: _load, child: const Text('إعادة المحاولة')),
                ],
              )
            : CircularProgressIndicator(color: fg),
      );
    }

    // cream paper: multiply white -> cream; night: invert to light text on black
    final ColorFilter filter = widget.night
        ? const ColorFilter.matrix(<double>[
            -0.91, 0, 0, 0, 232, //
            0, -0.87, 0, 0, 223,
            0, 0, -0.78, 0, 200,
            0, 0, 0, 1, 0,
          ])
        : const ColorFilter.mode(_cream, BlendMode.multiply);

    return SafeArea(
      child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: ColorFiltered(
              colorFilter: filter,
              child: Image.file(
                _file!,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
      ),
    );
  }
}
