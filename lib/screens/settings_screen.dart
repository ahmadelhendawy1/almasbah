/// Settings Screen
/// App settings including theme, notifications, and controls
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme/app_themes.dart';
import '../l10n/app_localizations.dart';
import '../services/native_bridge.dart';
import 'permissions_screen.dart';
import '../services/notification_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final themeData = AppThemes.getThemeData(appState.currentTheme);
    final l10n = AppLocalizations(appState.currentLocale);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: themeData.glassBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: themeData.glassBorder, width: 2),
            ),
            child: Row(
              children: [
                const Text('⚙️', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 10),
                Text(
                  l10n.get('settingsTitle'),
                  style: TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: themeData.textPrimary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Controls section
          _SectionHeader(
            title: l10n.get('controlSection'),
            icon: '🎮',
            themeData: themeData,
          ),
          const SizedBox(height: 8),

          _buildControlsGrid(context, appState, themeData, l10n),

          const SizedBox(height: 20),

          // Notifications section
          _SectionHeader(
            title: l10n.get('notificationsSection'),
            icon: '🔔',
            themeData: themeData,
          ),
          const SizedBox(height: 8),

          _ReminderRow(
            icon: '🌅',
            title: l10n.get('morningReminder'),
            value: appState.morningNotification,
            minutes: appState.morningMinutes,
            onChanged: (_) => appState.toggleMorningNotification(),
            onTime: (m) => appState.setReminderTime('morning', m),
            themeData: themeData,
          ),
          const SizedBox(height: 8),
          _ReminderRow(
            icon: '🌃',
            title: l10n.get('eveningReminder'),
            value: appState.eveningNotification,
            minutes: appState.eveningMinutes,
            onChanged: (_) => appState.toggleEveningNotification(),
            onTime: (m) => appState.setReminderTime('evening', m),
            themeData: themeData,
          ),
          const SizedBox(height: 8),
          _ReminderRow(
            icon: '😴',
            title: l10n.get('sleepReminder'),
            value: appState.sleepNotification,
            minutes: appState.sleepMinutes,
            onChanged: (_) => appState.toggleSleepNotification(),
            onTime: (m) => appState.setReminderTime('sleep', m),
            themeData: themeData,
          ),
          const SizedBox(height: 8),
          _SettingToggle(
            icon: '📿',
            title: l10n.get('dailyReminder'),
            value: appState.dailyNotification,
            onChanged: (_) => appState.toggleDailyNotification(),
            themeData: themeData,
          ),

          if (!appState.exactAlarmsAllowed) ...[
            const SizedBox(height: 10),
            _ActionTile(
              icon: '⏰',
              title: l10n.get('exactAlarmWarning'),
              action: l10n.get('allow'),
              themeData: themeData,
              onTap: appState.requestExactAlarms,
            ),
          ],
          const SizedBox(height: 8),
          _ActionTile(
            icon: '🛡️',
            title: 'مراجعة كل أذونات التطبيق (الإشعارات، المنبهات، البطارية، الموقع)',
            action: 'فتح',
            themeData: themeData,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PermissionsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _ActionTile(
            icon: '🔋',
            title: l10n.get('batteryHint'),
            action: l10n.get('open'),
            themeData: themeData,
            onTap: NativeBridge.openBatterySettings,
          ),

          const SizedBox(height: 12),

          // Test Notification Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ElevatedButton.icon(
              onPressed: () {
                appState.showTestNotification();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.get('testNotificationSent'))),
                );
              },
              icon: const Text('🔔'),
              label: Text(l10n.get('testNotification')),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                backgroundColor: themeData.accentPrimary.withOpacity(0.1),
                foregroundColor: themeData.accentPrimary,
                elevation: 0,
                side: BorderSide(
                  color: themeData.accentPrimary.withOpacity(0.3),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Salawat voice reminder
          _SectionHeader(
            title: l10n.get('salawatSection'),
            icon: '🤍',
            themeData: themeData,
          ),
          const SizedBox(height: 8),
          _buildSalawat(context, appState, themeData, l10n),

          const SizedBox(height: 20),

          // General settings
          _SectionHeader(
            title: l10n.get('generalSection'),
            icon: '⚡',
            themeData: themeData,
          ),
          const SizedBox(height: 8),

          _SettingToggle(
            icon: '📳',
            title: l10n.get('vibration'),
            value: appState.vibrationEnabled,
            onChanged: (_) => appState.toggleVibration(),
            themeData: themeData,
          ),
          const SizedBox(height: 8),
          _SettingToggle(
            icon: appState.soundEnabled ? '🔊' : '🔇',
            title: l10n.get('sound'),
            value: appState.soundEnabled,
            onChanged: (_) => appState.toggleSound(),
            themeData: themeData,
          ),

          const SizedBox(height: 20),

          // Language section
          _SectionHeader(
            title: l10n.get('languageSection'),
            icon: '🌐',
            themeData: themeData,
          ),
          const SizedBox(height: 8),

          _buildLanguageSelector(context, appState, themeData, l10n),

          const SizedBox(height: 20),

          // Theme section
          _SectionHeader(
            title: l10n.get('themeSection'),
            icon: '🎨',
            themeData: themeData,
          ),
          const SizedBox(height: 8),

          _buildThemeSelector(appState, themeData),

          const SizedBox(height: 20),

          // About section
          _buildAbout(themeData, l10n),

          const SizedBox(height: 120), // Space for bottom nav
        ],
      ),
    );
  }

  Widget _buildSalawat(
    BuildContext context,
    AppState appState,
    AppThemeData themeData,
    AppLocalizations l10n,
  ) {
    String hourLabel(int h) {
      final h12 = h % 12 == 0 ? 12 : h % 12;
      return '$h12 ${h < 12 ? 'ص' : 'م'}';
    }

    final voices = <String, String>{
      ...NotificationService.salawatVoices,
      'silent': l10n.get('silent'),
    };

    Widget row(String icon, String title, Widget trailing) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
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
                    style: TextStyle(
                        fontSize: 14.5, color: themeData.textPrimary)),
              ),
              trailing,
            ],
          ),
        );

    DropdownButton<T> dd<T>(T value, Map<T, String> items, ValueChanged<T?> on) =>
        DropdownButton<T>(
          value: value,
          underline: const SizedBox(),
          dropdownColor: themeData.bgPrimary,
          style: TextStyle(color: themeData.textPrimary, fontSize: 14),
          items: items.entries
              .map((e) => DropdownMenuItem<T>(value: e.key, child: Text(e.value)))
              .toList(),
          onChanged: on,
        );

    final hours = {for (var h = 0; h < 24; h++) h: hourLabel(h)};

    return Column(
      children: [
        _SettingToggle(
          icon: '🔊',
          title: l10n.get('salawatReminder'),
          value: appState.salawatEnabled,
          onChanged: (v) => appState.setSalawat(enabled: v),
          themeData: themeData,
        ),
        const SizedBox(height: 8),
        if (appState.salawatEnabled) ...[
          row(
            '⏱️',
            l10n.get('every'),
            dd<int>(
              appState.salawatInterval,
              {
                15: '15 ${l10n.get('minutes')}',
                30: '30 ${l10n.get('minutes')}',
                60: l10n.get('hour1'),
                120: l10n.get('hour2'),
                180: l10n.get('hour3'),
                240: l10n.get('hour4'),
              },
              (v) => appState.setSalawat(interval: v),
            ),
          ),
          row('🌤️', l10n.get('fromHour'),
              dd<int>(appState.salawatStart, hours, (v) => appState.setSalawat(start: v))),
          row('🌙', l10n.get('toHour'),
              dd<int>(appState.salawatEnd, hours, (v) => appState.setSalawat(end: v))),
          row(
            '🎙️',
            l10n.get('voice'),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                dd<String>(appState.salawatVoice, voices, (v) {
                  if (v == null) return;
                  appState.setSalawat(voice: v);
                  appState.previewSalawatVoice(v);
                }),
                IconButton(
                  icon: Icon(Icons.play_circle_fill_rounded,
                      color: themeData.accentPrimary),
                  onPressed: () => appState.previewSalawatVoice(),
                ),
              ],
            ),
          ),
          _SettingToggle(
            icon: '🔕',
            title: 'احترام الوضع الصامت (لا صوت لو الهاتف صامت)',
            value: appState.salawatRespectSilent,
            onChanged: (v) => appState.setSalawat(respectSilent: v),
            themeData: themeData,
          ),
          const SizedBox(height: 6),
          FutureBuilder<String>(
            future: NativeBridge.salawatStatus(),
            builder: (ctx, snap) => (snap.data ?? '').isEmpty
                ? const SizedBox()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('آخر تذكير: ${snap.data}',
                        style: TextStyle(
                            fontSize: 12, color: themeData.textSecondary)),
                  ),
          ),
          OutlinedButton.icon(
            onPressed: appState.testSalawatNotification,
            icon: const Text('🤍'),
            label: Text(l10n.get('testSalawat')),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 46),
              foregroundColor: themeData.accentPrimary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLanguageSelector(
    BuildContext context,
    AppState appState,
    AppThemeData themeData,
    AppLocalizations l10n,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: themeData.glassBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: themeData.glassBorder),
      ),
      child: Column(
        children: AppLocalizations.supportedLocales.map((locale) {
          final isActive = appState.currentLocale == locale;
          final name = AppLocalizations.localeNames[locale] ?? locale;

          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: GestureDetector(
              onTap: () => appState.setLocale(locale),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  gradient: isActive
                      ? LinearGradient(
                          colors: [
                            themeData.accentPrimary,
                            themeData.accentSecondary,
                          ],
                        )
                      : null,
                  color: isActive ? null : themeData.glassBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isActive
                        ? Colors.transparent
                        : themeData.glassBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      _getFlagEmoji(locale),
                      style: const TextStyle(fontSize: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: isActive
                              ? Colors.white
                              : themeData.textPrimary,
                        ),
                      ),
                    ),
                    if (isActive)
                      const Icon(
                        Icons.check_circle,
                        color: Colors.white,
                        size: 20,
                      ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _getFlagEmoji(String locale) {
    switch (locale) {
      case 'ar':
        return '🇸🇦';
      case 'en':
        return '🇬🇧';
      case 'fr':
        return '🇫🇷';
      case 'nl':
        return '🇳🇱';
      case 'es':
        return '🇪🇸';
      case 'tr':
        return '🇹🇷';
      case 'id':
        return '🇮🇩';
      default:
        return '🌐';
    }
  }

  Widget _buildControlsGrid(
    BuildContext context,
    AppState appState,
    AppThemeData themeData,
    AppLocalizations l10n,
  ) {
    return Row(
      children: [
        Expanded(
          child: _ControlCard(
            icon: '🔄',
            label: l10n.get('reset'),
            themeData: themeData,
            onTap: () {
              appState.resetCurrent();
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.get('resetDone'))));
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ControlCard(
            icon: '🗑️',
            label: l10n.get('clearAll'),
            themeData: themeData,
            onTap: () => _confirmResetAll(context, appState, l10n),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ControlCard(
            icon: '⏭️',
            label: l10n.get('next'),
            themeData: themeData,
            onTap: appState.nextZikr,
          ),
        ),
      ],
    );
  }

  void _confirmResetAll(
    BuildContext context,
    AppState appState,
    AppLocalizations l10n,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.get('clearAllConfirm')),
        content: Text(l10n.get('clearAllDesc')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.get('cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              appState.resetAll();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.get('clearedAll'))));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(l10n.get('clear')),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeSelector(AppState appState, AppThemeData themeData) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: themeData.glassBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: themeData.glassBorder),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: AppTheme.values.map((theme) {
          final isActive = appState.currentTheme == theme;
          final data = AppThemes.getThemeData(theme);

          return GestureDetector(
            onTap: () => appState.setTheme(theme),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 100,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              decoration: BoxDecoration(
                gradient: isActive
                    ? LinearGradient(
                        colors: [data.accentPrimary, data.accentSecondary],
                      )
                    : null,
                color: isActive ? null : data.glassBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isActive ? Colors.transparent : data.glassBorder,
                  width: 2,
                ),
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: data.accentPrimary.withOpacity(0.4),
                          blurRadius: 12,
                        ),
                      ]
                    : null,
              ),
              child: Column(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [data.orbGradient1, data.orbGradient2],
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppThemes.getThemeName(theme),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isActive ? Colors.white : themeData.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAbout(AppThemeData themeData, AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: themeData.glassBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: themeData.glassBorder),
      ),
      child: Column(
        children: [
          const Text('📿', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 8),
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [themeData.accentPrimary, themeData.accentSecondary],
            ).createShader(bounds),
            child: Text(
              l10n.get('appName'),
              style: const TextStyle(
                fontFamily: 'Amiri',
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${l10n.get("version")} 2.13.0',
                style: TextStyle(fontSize: 12, color: themeData.textSecondary),
              ),
              Text('  •  ', style: TextStyle(fontSize: 12, color: themeData.textSecondary)),
              InkWell(
                onTap: () => NativeBridge.openUrl('https://ai4edutech.com'),
                child: Text(
                  '🌐 ai4edutech.com',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: themeData.accentPrimary,
                    decoration: TextDecoration.underline,
                    decorationColor: themeData.accentPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.get('appDescription'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: themeData.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.get('copyright'),
            style: TextStyle(
              fontSize: 11,
              color: themeData.textSecondary.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String icon;
  final AppThemeData themeData;

  const _SectionHeader({
    required this.title,
    required this.icon,
    required this.themeData,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: themeData.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _ControlCard extends StatelessWidget {
  final String icon;
  final String label;
  final AppThemeData themeData;
  final VoidCallback onTap;

  const _ControlCard({
    required this.icon,
    required this.label,
    required this.themeData,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: themeData.glassBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: themeData.glassBorder),
        ),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 28)),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: themeData.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingToggle extends StatelessWidget {
  final String icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final AppThemeData themeData;

  const _SettingToggle({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    required this.themeData,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
            child: Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: themeData.textPrimary,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => onChanged(!value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 50,
              height: 28,
              decoration: BoxDecoration(
                color: value
                    ? themeData.accentPrimary
                    : Colors.black.withOpacity(0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment: value ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  final String icon;
  final String title;
  final bool value;
  final int minutes;
  final ValueChanged<bool> onChanged;
  final ValueChanged<int> onTime;
  final AppThemeData themeData;

  const _ReminderRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.minutes,
    required this.onChanged,
    required this.onTime,
    required this.themeData,
  });

  String _fmt(int m) {
    final h = m ~/ 60;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${(m % 60).toString().padLeft(2, '0')} ${h < 12 ? 'ص' : 'م'}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: themeData.textPrimary)),
          ),
          TextButton(
            onPressed: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime:
                    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
              );
              if (picked != null) onTime(picked.hour * 60 + picked.minute);
            },
            child: Text(_fmt(minutes),
                style: TextStyle(color: themeData.accentPrimary)),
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
}

class _ActionTile extends StatelessWidget {
  final String icon;
  final String title;
  final String action;
  final VoidCallback onTap;
  final AppThemeData themeData;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.action,
    required this.onTap,
    required this.themeData,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: themeData.glassBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: themeData.glassBorder),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  style: TextStyle(fontSize: 12.5, color: themeData.textPrimary)),
            ),
            TextButton(onPressed: onTap, child: Text(action)),
          ],
        ),
      );
}
