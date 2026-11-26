/// Islamic Quote Card Widget
/// Displays rotating Islamic quotes and verses
library;

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/azkar_data.dart';
import '../providers/app_state.dart';
import '../theme/app_themes.dart';

class IslamicQuoteCard extends StatefulWidget {
  const IslamicQuoteCard({super.key});

  @override
  State<IslamicQuoteCard> createState() => _IslamicQuoteCardState();
}

class _IslamicQuoteCardState extends State<IslamicQuoteCard> {
  static const List<Map<String, String>> _quotes =
      AzkarDatabase.encouragements;

  late Timer _timer;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = Random().nextInt(_quotes.length);
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      setState(() {
        _currentIndex = (_currentIndex + 1) % _quotes.length;
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final themeData = AppThemes.getThemeData(appState.currentTheme);
    // Rule: if the current zikr has its own virtue hadith, always show THAT one.
    // Only azkar without a specific virtue get the rotating general reminders.
    final zikr = appState.currentZikr;
    final hasOwn = zikr != null && zikr.fadl != null && zikr.fadl!.isNotEmpty;
    final Map<String, String> quote = hasOwn
        ? {'text': zikr.fadl!, 'source': zikr.source ?? ''}
        : _quotes[_currentIndex];
    final cardKey = hasOwn ? 'z${zikr.id}' : 'q$_currentIndex';

    return GestureDetector(
      onTap: () => showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          content: SingleChildScrollView(
            child: Text(
              '${quote['text']}\n\n${quote['source']}',
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: 'Amiri', fontSize: 17, height: 1.7),
            ),
          ),
        ),
      ),
      child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: Container(
        key: ValueKey(cardKey),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: themeData.glassBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: themeData.glassBorder, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasOwn)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '✨ فضل هذا الذكر',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: themeData.accentSecondary,
                  ),
                ),
              ),
            Text(
              quote['text']!,
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                height: 1.4,
                color: themeData.accentPrimary,
              ),
            ),
            const SizedBox(height: 2),
            if (quote['source']!.isNotEmpty)
            Text(
              quote['source']!,
              style: TextStyle(
                fontSize: 10,
                fontStyle: FontStyle.italic,
                color: themeData.textSecondary,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
