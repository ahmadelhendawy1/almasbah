/// Adhan voice picker (bottom sheet): download / preview / choose from phone.
library;

import 'package:flutter/material.dart';

import '../services/adhan_service.dart';
import '../services/native_bridge.dart';
import '../theme/app_themes.dart';

/// Returns the chosen id, or null.
Future<String?> showAdhanPicker(
  BuildContext context, {
  required AppThemeData themeData,
  required String currentId,
  required bool fajr,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: themeData.bgPrimary,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _AdhanPickerSheet(
        themeData: themeData, currentId: currentId, fajr: fajr),
  );
}

class _AdhanPickerSheet extends StatefulWidget {
  final AppThemeData themeData;
  final String currentId;
  final bool fajr;
  const _AdhanPickerSheet(
      {required this.themeData, required this.currentId, required this.fajr});

  @override
  State<_AdhanPickerSheet> createState() => _AdhanPickerSheetState();
}

class _AdhanPickerSheetState extends State<_AdhanPickerSheet> {
  final Map<String, bool> _available = {};
  final Map<String, double> _progress = {};
  String? _message;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    for (final v in AdhanService.catalog) {
      _available[v.id] = await AdhanService.isAvailable(v.id);
    }
    final customId = widget.fajr ? AdhanService.customFajrId : AdhanService.customId;
    _available[customId] = await AdhanService.isAvailable(customId);
    if (mounted) setState(() {});
  }

  Future<void> _download(String id) async {
    setState(() {
      _progress[id] = 0;
      _message = null;
    });
    final err = await AdhanService.download(id, onProgress: (p) {
      if (mounted) setState(() => _progress[id] = p);
    });
    _progress.remove(id);
    _message = err;
    await _refresh();
  }

  Future<void> _preview(String id) async {
    final path = await AdhanService.pathOf(id);
    final ok = await NativeBridge.previewAdhan(path);
    if (!ok && mounted) setState(() => _message = 'تعذّر التشغيل');
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.themeData;
    final customId = widget.fajr ? AdhanService.customFajrId : AdhanService.customId;
    final voices = AdhanService.catalog;

    Widget tile(String id, String name, String origin) {
      final available = _available[id] ?? false;
      final progress = _progress[id];
      final selected = id == widget.currentId;
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? t.accentPrimary.withOpacity(0.14) : t.glassBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? t.accentPrimary : t.glassBorder),
        ),
        child: ListTile(
          leading: Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: t.accentPrimary,
          ),
          title: Text(name,
              style: TextStyle(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.bold,
                  color: t.textPrimary)),
          subtitle: Text(
            progress != null
                ? 'جارِ التحميل ${(progress * 100).round()}%'
                : available
                    ? '$origin • جاهز'
                    : '$origin • اضغط ⬇ للتحميل',
            style: TextStyle(fontSize: 12, color: t.textSecondary),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (available)
                IconButton(
                  icon: Icon(Icons.play_circle_fill_rounded, color: t.accentPrimary),
                  onPressed: () => _preview(id),
                )
              else if (progress == null && id != customId)
                IconButton(
                  icon: Icon(Icons.download_rounded, color: t.accentPrimary),
                  onPressed: () => _download(id),
                ),
            ],
          ),
          onTap: available ? () => Navigator.pop(context, id) : null,
        ),
      );
    }

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      builder: (ctx, scroll) => Directionality(
        textDirection: TextDirection.rtl,
        child: ListView(
          controller: scroll,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Text(
                widget.fajr ? '🌄 صوت أذان الفجر' : '🕌 صوت الأذان',
                style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: t.textPrimary),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'حمّل الصوت مرة واحدة ثم اختره. التشغيل يعمل بدون إنترنت بعد التحميل.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: t.textSecondary),
              ),
            ),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(_message!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.orange)),
              ),
            if (widget.fajr)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: ListTile(
                  leading: Icon(
                    widget.currentId == 'same'
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: t.accentPrimary,
                  ),
                  title: Text('نفس أذان باقي الصلوات',
                      style: TextStyle(color: t.textPrimary)),
                  onTap: () => Navigator.pop(context, 'same'),
                ),
              ),
            for (final v in voices.where((v) => v.fajr == widget.fajr || !widget.fajr))
              tile(v.id, v.nameAr, v.origin),
            if (widget.fajr)
              for (final v in voices.where((v) => !v.fajr)) tile(v.id, v.nameAr, v.origin),
            const Divider(height: 24),
            tile(customId, '📁 ملف أذان من هاتفي', 'أي ملف صوتي'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton.icon(
                onPressed: () async {
                  final err = await AdhanService.pickCustom(fajr: widget.fajr);
                  if (err == null && context.mounted) {
                    Navigator.pop(context, customId);
                  } else {
                    setState(() => _message = err);
                  }
                },
                icon: const Icon(Icons.folder_open_rounded),
                label: const Text('اختيار ملف من الهاتف'),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
