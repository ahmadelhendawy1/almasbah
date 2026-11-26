/// Zikr Display Card Widget
/// Shows the current zikr text, source, and target info
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme/app_themes.dart';

class ZikrDisplayCard extends StatelessWidget {
  const ZikrDisplayCard({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final themeData = AppThemes.getThemeData(appState.currentTheme);
    final zikr = appState.currentZikr;

    if (zikr == null) {
      return const SizedBox();
    }

    final effectiveTarget = appState.getEffectiveTarget(zikr);
    final originalTarget = zikr.target;

    String targetInfo;
    if (effectiveTarget == 0) {
      targetInfo = 'بلا حد';
    } else if (effectiveTarget != originalTarget) {
      targetInfo = 'الهدف: $effectiveTarget مرة (الأصل: $originalTarget)';
    } else {
      targetInfo = 'الهدف: $effectiveTarget مرة';
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxHeight: 220,
      ), // Limit height to prevent overlap
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: themeData.glassBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: themeData.glassBorder, width: 2),
          boxShadow: [
            BoxShadow(
              color: themeData.accentPrimary.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Zikr text (scrollable if too long)
            Flexible(
              child: SingleChildScrollView(
                child: Text(
                  zikr.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    height: 1.5,
                    color: themeData.textPrimary,
                  ),
                ),
              ),
            ),

            // Source
            if (zikr.source != null && zikr.source!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                zikr.source!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: themeData.accentPrimary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            // Virtue (fadl) - one line, encourages the user
            if (zikr.fadl != null && zikr.fadl!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                '✨ ${zikr.fadl!}',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 13,
                  height: 1.4,
                  color: themeData.accentSecondary,
                ),
              ),
            ],

            // Target info
            const SizedBox(height: 4),
            Text(
              targetInfo,
              style: TextStyle(fontSize: 11, color: themeData.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
