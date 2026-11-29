/// Home Screen - Main counter and navigation
/// Displays the orb counter, zikr text, and bottom navigation
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme/app_themes.dart';
import '../widgets/counter_orb.dart';
import '../widgets/zikr_display.dart';
import '../widgets/islamic_quote.dart';
import '../l10n/app_localizations.dart';
import 'library_screen.dart';
import 'prayer_screen.dart';
import 'mushaf_screen.dart';
import 'settings_screen.dart';
import 'permissions_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const _CounterView(),
    const LibraryScreen(),
    const MushafScreen(),
    const PrayerScreen(),
    const SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // first launch: ask for every permission the app needs
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) PermissionsScreen.showIfNeeded(context);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // counts may have changed from the home-screen orb widget
      context.read<AppState>().reloadFromDisk();
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final themeData = AppThemes.getThemeData(appState.currentTheme);

    final requested = appState.takeRequestedTab();
    if (requested != null && requested != _currentIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _currentIndex = requested);
      });
    }

    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: BoxDecoration(
          color: themeData.bgPrimary,
          gradient: RadialGradient(
            center: const Alignment(-0.7, -0.6),
            radius: 1.0,
            colors: [themeData.bgGradient1, Colors.transparent],
          ),
        ),
        child: Stack(
          children: [
            // Secondary gradient
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.7, 0.6),
                    radius: 1.0,
                    colors: [themeData.bgGradient2, Colors.transparent],
                  ),
                ),
              ),
            ),
            // Content
            SafeArea(bottom: false, child: _screens[_currentIndex]),

            // Completion Overlay (Arabic Visual Confirmation)
            if (appState.isCompleted)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.4),
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 600),
                      tween: Tween(begin: 0.0, end: 1.0),
                      curve: Curves.elasticOut,
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: Opacity(
                            opacity: value.clamp(0.0, 1.0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: 24,
                              ),
                              decoration: BoxDecoration(
                                color: themeData.glassBg,
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                  color: themeData.accentPrimary,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: themeData.accentPrimary.withOpacity(
                                      0.5,
                                    ),
                                    blurRadius: 30,
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    '✨',
                                    style: TextStyle(fontSize: 40),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'تم بحمد الله',
                                    style: TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: themeData.accentPrimary,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black.withOpacity(0.3),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'بَارَكَ اللَّهُ فِيكَ',
                                    style: TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 18,
                                      color: themeData.textPrimary.withOpacity(
                                        0.8,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(context, themeData),
    );
  }

  Widget _buildBottomNav(BuildContext context, AppThemeData themeData) {
    final appState = context.read<AppState>();
    final l10n = AppLocalizations(appState.currentLocale);

    return Container(
      decoration: BoxDecoration(
        color: themeData.glassBg,
        border: Border(top: BorderSide(color: themeData.glassBorder, width: 2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: '📿',
                label: l10n.get('navCounter'),
                isActive: _currentIndex == 0,
                themeData: themeData,
                onTap: () => setState(() => _currentIndex = 0),
              ),
              _NavItem(
                icon: '📚',
                label: l10n.get('navLibrary'),
                isActive: _currentIndex == 1,
                themeData: themeData,
                onTap: () => setState(() => _currentIndex = 1),
              ),
              _NavItem(
                icon: '📖',
                label: 'المصحف',
                isActive: _currentIndex == 2,
                themeData: themeData,
                onTap: () => setState(() => _currentIndex = 2),
              ),
              _NavItem(
                icon: '🕌',
                label: l10n.get('navPrayer'),
                isActive: _currentIndex == 3,
                themeData: themeData,
                onTap: () => setState(() => _currentIndex = 3),
              ),
              _NavItem(
                icon: '⚙️',
                label: l10n.get('navSettings'),
                isActive: _currentIndex == 4,
                themeData: themeData,
                onTap: () => setState(() => _currentIndex = 4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String icon;
  final String label;
  final bool isActive;
  final AppThemeData themeData;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.themeData,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          gradient: isActive
              ? LinearGradient(
                  colors: [themeData.accentPrimary, themeData.accentSecondary],
                )
              : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: themeData.accentPrimary.withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : themeData.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CounterView extends StatelessWidget {
  const _CounterView();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final themeData = AppThemes.getThemeData(appState.currentTheme);

    return Column(
      children: [
        // Top bar
        Padding(
          padding: const EdgeInsets.all(12),
          child: _buildTopBar(context, appState, themeData),
        ),

        // Quote
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: IslamicQuoteCard(),
        ),

        const SizedBox(height: 10),

        // Zikr display (flexible, can shrink if needed)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: ZikrDisplayCard(),
        ),

        const SizedBox(height: 12),

        // Counter orb: scales down to fit the space that is left,
        // always a complete circle and never under the bottom bar.
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420, maxHeight: 330),
                child: FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: 320,
                  height: 250,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const CounterOrb(),
                      Positioned(
                        right: 0,
                        bottom: 8,
                        child: _buildResetButtonIcon(context, appState, themeData),
                      ),
                    ],
                  ),
                ),
              ),
              ),
            ),
          ),
        ),

        // Footer + Space for bottom nav bar
        Padding(
          // extendBody: padding.bottom = bottom nav bar + system navigation bar
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).padding.bottom + 6, top: 2),
          child: Text(
            'Ai4edutech.com • v2.10',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: themeData.textSecondary.withOpacity(0.5),
              letterSpacing: 1.2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResetButtonIcon(
    BuildContext context,
    AppState appState,
    AppThemeData themeData,
  ) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: themeData.glassBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: themeData.glassBorder),
            ),
            title: Text(
              'تصفير العداد',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: 'Amiri',
                color: themeData.textPrimary,
              ),
            ),
            content: Text(
              'هل تريد تصفير العداد الحالي؟',
              textAlign: TextAlign.right,
              style: TextStyle(color: themeData.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'إلغاء',
                  style: TextStyle(color: themeData.textSecondary),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  appState.resetCurrent();
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: themeData.accentPrimary,
                ),
                child: const Text('تأكيد'),
              ),
            ],
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: themeData.glassBg,
          shape: BoxShape.circle,
          border: Border.all(color: themeData.glassBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          Icons.refresh_rounded,
          size: 20,
          color: themeData.accentPrimary,
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    AppState appState,
    AppThemeData themeData,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Title
          ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [themeData.accentPrimary, themeData.accentSecondary],
            ).createShader(bounds),
            child: const Text(
              'مسبحتي',
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),

          // Actions
          Row(
            children: [
              _GlassButton(
                icon: '🎨',
                themeData: themeData,
                onTap: appState.cycleTheme,
              ),
              const SizedBox(width: 8),
              _GlassButton(
                icon: appState.soundEnabled ? '🔊' : '🔇',
                themeData: themeData,
                onTap: appState.toggleSound,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  final String icon;
  final AppThemeData themeData;
  final VoidCallback onTap;

  const _GlassButton({
    required this.icon,
    required this.themeData,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: themeData.glassBg,
          shape: BoxShape.circle,
          border: Border.all(color: themeData.glassBorder, width: 2),
          boxShadow: [
            BoxShadow(
              color: themeData.accentPrimary.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(child: Text(icon, style: const TextStyle(fontSize: 18))),
      ),
    );
  }
}
