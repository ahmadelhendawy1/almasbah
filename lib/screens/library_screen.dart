/// Library Screen
/// Browse azkar by category. Tap any card to count it right here
/// (quick count) or send it to the orb counter.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/azkar_data.dart';
import '../providers/app_state.dart';
import '../theme/app_themes.dart';
import '../l10n/app_localizations.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Strip Arabic diacritics so search works with or without tashkeel.
  static String _normalize(String s) {
    return s
        .replaceAll(RegExp(r'[ؐ-ًؚ-ٰٟۖ-ۭـ]'), '')
        .replaceAll(RegExp('[أإآٱ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي');
  }

  List<Zikr> _visibleAzkar(AppState appState) {
    if (_query.trim().isEmpty) return appState.filteredAzkar;
    final q = _normalize(_query.trim());
    final all = [...AzkarDatabase.getAllAzkar(), ...appState.customAzkar];
    return all
        .where((z) =>
            _normalize(z.text).contains(q) ||
            _normalize(z.fadl ?? '').contains(q) ||
            _normalize(z.source ?? '').contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final themeData = AppThemes.getThemeData(appState.currentTheme);
    final l10n = AppLocalizations(appState.currentLocale);
    final azkar = _visibleAzkar(appState);

    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: themeData.glassBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: themeData.glassBorder, width: 1.5),
            ),
            child: Row(
              children: [
                const Text('📚', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.get('libraryTitle'),
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: themeData.textPrimary,
                        ),
                      ),
                      Text(
                        l10n.get('tapToCountHint'),
                        style: TextStyle(
                          fontSize: 11,
                          color: themeData.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _RoundIcon(
                  icon: Icons.add_rounded,
                  themeData: themeData,
                  filled: true,
                  onTap: () => _showAddDialog(context, appState, l10n),
                ),
              ],
            ),
          ),
        ),

        // Search
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: themeData.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: themeData.glassBg,
              prefixIcon:
                  Icon(Icons.search_rounded, color: themeData.textSecondary),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: Icon(Icons.close_rounded,
                          color: themeData.textSecondary),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              hintText: l10n.get('searchHint'),
              hintStyle:
                  TextStyle(color: themeData.textSecondary, fontSize: 13),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: themeData.glassBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: themeData.glassBorder),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Category tabs
        if (_query.isEmpty) _buildCategoryTabs(appState, themeData, l10n),
        const SizedBox(height: 6),

        // List
        Expanded(
          child: azkar.isEmpty
              ? Center(
                  child: Text(
                    l10n.get('noAzkarInCategory'),
                    style: TextStyle(color: themeData.textSecondary),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 110),
                  itemCount: azkar.length,
                  itemBuilder: (context, index) =>
                      _ZikrCard(zikr: azkar[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildCategoryTabs(
    AppState appState,
    AppThemeData themeData,
    AppLocalizations l10n,
  ) {
    final categories = <Map<String, String>>[
      {'key': 'all', 'name': l10n.get('allCategory'), 'icon': '✨'},
      for (final e in AzkarDatabase.categories.entries)
        {'key': e.key, 'name': e.value.name, 'icon': e.value.icon},
      {'key': 'custom', 'name': l10n.get('customCategory'), 'icon': '⭐'},
    ];

    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final key = cat['key']!;
          final isActive = appState.activeCategory == key;
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: GestureDetector(
              onTap: () => appState.setCategory(key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  gradient: isActive
                      ? LinearGradient(colors: [
                          themeData.accentPrimary,
                          themeData.accentSecondary
                        ])
                      : null,
                  color: isActive ? null : themeData.glassBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isActive ? Colors.transparent : themeData.glassBorder,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(cat['icon']!, style: const TextStyle(fontSize: 13)),
                    const SizedBox(width: 4),
                    Text(
                      cat['name']!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isActive ? Colors.white : themeData.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAddDialog(
      BuildContext context, AppState appState, AppLocalizations l10n) {
    final textCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '33');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.get('addCustomZikr'), textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: textCtrl,
              maxLines: 3,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: 'Amiri', fontSize: 16),
              decoration: InputDecoration(labelText: l10n.get('zikrText')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.get('targetHint')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.get('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              final text = textCtrl.text.trim();
              if (text.isEmpty) return;
              final target = int.tryParse(targetCtrl.text) ?? 33;
              final cat = appState.activeCategory == 'all' ||
                      appState.activeCategory == 'custom'
                  ? 'tasbih'
                  : appState.activeCategory;
              appState.addCustomZikr(text, target, cat);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.get('addedSuccess'))));
            },
            child: Text(l10n.get('add')),
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
class _ZikrCard extends StatefulWidget {
  final Zikr zikr;
  const _ZikrCard({required this.zikr});

  @override
  State<_ZikrCard> createState() => _ZikrCardState();
}

class _ZikrCardState extends State<_ZikrCard>
    with SingleTickerProviderStateMixin {
  bool _fadlOpen = false;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
    lowerBound: 0.0,
    upperBound: 1.0,
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _count(AppState appState, AppLocalizations l10n) {
    _pulse.forward(from: 0).then((_) => _pulse.reverse());
    final done = appState.incrementZikr(widget.zikr.id);
    if (done) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('✅ ${l10n.get('completedPraise')} - ${l10n.get('barakAllah')}'),
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final themeData = AppThemes.getThemeData(appState.currentTheme);
    final l10n = AppLocalizations(appState.currentLocale);
    final zikr = widget.zikr;

    final count = appState.countOf(zikr.id);
    final target = appState.getEffectiveTarget(zikr);
    final isDone = target > 0 && count >= target;
    final isOnOrb = appState.currentZikrId == zikr.id;
    final progress = target > 0 ? (count / target).clamp(0.0, 1.0) : 0.0;

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) =>
          Transform.scale(scale: 1 - _pulse.value * 0.02, child: child),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: themeData.glassBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDone
                ? themeData.successColor
                : isOnOrb
                    ? themeData.accentPrimary
                    : themeData.glassBorder,
            width: isDone || isOnOrb ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: (isDone ? themeData.successColor : themeData.accentPrimary)
                  .withOpacity(0.08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _count(appState, l10n),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ---- top row: source + target
                  Row(
                    children: [
                      if (zikr.source != null && zikr.source!.isNotEmpty)
                        Flexible(
                          child: Text(
                            zikr.source!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: themeData.accentPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                      const SizedBox(width: 8),
                      if (isOnOrb)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: Text('📿',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: themeData.accentPrimary)),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: themeData.accentPrimary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          target == 0 ? '∞' : '× $target',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: themeData.accentPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // ---- zikr text
                  Text(
                    zikr.text,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: zikr.text.length > 220 ? 16 : 18,
                      fontWeight: FontWeight.bold,
                      height: 1.75,
                      color: themeData.textPrimary,
                    ),
                  ),

                  // ---- virtue (fadl)
                  if (zikr.fadl != null && zikr.fadl!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () => setState(() => _fadlOpen = !_fadlOpen),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                        decoration: BoxDecoration(
                          color: themeData.accentSecondary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color:
                                  themeData.accentSecondary.withOpacity(0.25)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Text('✨', style: TextStyle(fontSize: 12)),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.get('virtue'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: themeData.accentSecondary,
                                  ),
                                ),
                                const Spacer(),
                                Icon(
                                  _fadlOpen
                                      ? Icons.expand_less_rounded
                                      : Icons.expand_more_rounded,
                                  size: 18,
                                  color: themeData.textSecondary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              zikr.fadl!,
                              maxLines: _fadlOpen ? null : 2,
                              overflow: _fadlOpen
                                  ? TextOverflow.visible
                                  : TextOverflow.ellipsis,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: 14,
                                height: 1.6,
                                color: themeData.textPrimary.withOpacity(0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),

                  // ---- progress
                  if (target > 0)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor:
                            themeData.textSecondary.withOpacity(0.15),
                        valueColor: AlwaysStoppedAnimation(isDone
                            ? themeData.successColor
                            : themeData.progressColor),
                      ),
                    ),
                  const SizedBox(height: 8),

                  // ---- bottom bar
                  Row(
                    children: [
                      // count pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isDone
                                ? [
                                    themeData.successColor,
                                    themeData.successColor.withOpacity(0.8)
                                  ]
                                : [
                                    themeData.accentPrimary,
                                    themeData.accentSecondary
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          isDone
                              ? '✓ $count'
                              : target > 0
                                  ? '$count / $target'
                                  : '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.get('tapToCount'),
                        style: TextStyle(
                            fontSize: 11, color: themeData.textSecondary),
                      ),
                      const Spacer(),
                      _SmallAction(
                        tooltip: l10n.get('sendToOrb'),
                        icon: Icons.radio_button_checked_rounded,
                        themeData: themeData,
                        highlight: true,
                        onTap: () => appState.sendToOrb(zikr.id),
                      ),
                      _SmallAction(
                        tooltip: l10n.get('resetZikr'),
                        icon: Icons.refresh_rounded,
                        themeData: themeData,
                        onTap: () => appState.resetZikr(zikr.id),
                      ),
                      _SmallAction(
                        tooltip: l10n.get('customTarget'),
                        icon: Icons.tune_rounded,
                        themeData: themeData,
                        onTap: () =>
                            _showCustomCountDialog(context, appState, l10n),
                      ),
                      if (zikr.isCustom) ...[
                        _SmallAction(
                          tooltip: l10n.get('edit'),
                          icon: Icons.edit_rounded,
                          themeData: themeData,
                          onTap: () => _showEditDialog(context, appState, l10n),
                        ),
                        _SmallAction(
                          tooltip: l10n.get('delete'),
                          icon: Icons.delete_outline_rounded,
                          themeData: themeData,
                          danger: true,
                          onTap: () => _confirmDelete(context, appState, l10n),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showCustomCountDialog(
      BuildContext context, AppState appState, AppLocalizations l10n) {
    final zikr = widget.zikr;
    final controller =
        TextEditingController(text: appState.getEffectiveTarget(zikr).toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('🔢 ${l10n.get('customTarget')}', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              decoration: InputDecoration(labelText: l10n.get('targetHint')),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [1, 3, 7, 10, 33, 100, 1000, 0].map((n) {
                return OutlinedButton(
                  onPressed: () => controller.text = '$n',
                  child: Text(n == 0 ? '∞' : '$n'),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Text(
              '💡 ${l10n.get('originalCount')}: ${zikr.target}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.get('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              final target = int.tryParse(controller.text) ?? zikr.target;
              appState.setCustomTarget(zikr.id, target);
              Navigator.pop(ctx);
            },
            child: Text(l10n.get('apply')),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(
      BuildContext context, AppState appState, AppLocalizations l10n) {
    final zikr = widget.zikr;
    final textController = TextEditingController(text: zikr.text);
    final targetController = TextEditingController(text: '${zikr.target}');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.get('edit'), textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: textController,
              maxLines: 3,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: 'Amiri'),
              decoration: InputDecoration(labelText: l10n.get('zikrText')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: targetController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.get('targetHint')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.get('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              final text = textController.text.trim();
              final target = int.tryParse(targetController.text) ?? 33;
              if (text.isNotEmpty) {
                appState.updateCustomZikr(zikr.id, text, target);
                Navigator.pop(ctx);
              }
            },
            child: Text(l10n.get('save')),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, AppState appState, AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.get('deleteConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.get('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              appState.deleteCustomZikr(widget.zikr.id);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(l10n.get('delete')),
          ),
        ],
      ),
    );
  }
}

class _SmallAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final AppThemeData themeData;
  final bool danger;
  final bool highlight;

  const _SmallAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.themeData,
    this.danger = false,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger
        ? Colors.redAccent
        : highlight
            ? themeData.accentPrimary
            : themeData.textSecondary;
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: Container(
          width: 34,
          height: 34,
          margin: const EdgeInsetsDirectional.only(start: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(highlight ? 0.15 : 0.08),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  final IconData icon;
  final AppThemeData themeData;
  final VoidCallback onTap;
  final bool filled;

  const _RoundIcon({
    required this.icon,
    required this.themeData,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          gradient: filled
              ? LinearGradient(
                  colors: [themeData.accentPrimary, themeData.accentSecondary])
              : null,
          color: filled ? null : themeData.glassBg,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: filled ? Colors.white : themeData.accentPrimary),
      ),
    );
  }
}
