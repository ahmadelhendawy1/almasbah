/// Al-Masbah Pro - Islamic Azkar Counter App
/// Main entry point for the Flutter application
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'providers/app_state.dart';
import 'screens/home_screen.dart';
import 'theme/app_themes.dart';
import 'services/notification_service.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Notifications + device timezone
  try {
    await NotificationService().init();
  } catch (e) {
    debugPrint('Notification init failed: $e');
  }

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(const AlMasbahApp());
}

class AlMasbahApp extends StatelessWidget {
  const AlMasbahApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final appState = AppState();
        appState.initialize();
        return appState;
      },
      child: Consumer<AppState>(
        builder: (context, appState, _) {
          final isRtl = appState.currentLocale == 'ar';

          return MaterialApp(
            title: AppLocalizations(appState.currentLocale).get('appName'),
            debugShowCheckedModeBanner: false,
            locale: Locale(appState.currentLocale),
            supportedLocales: const [
              Locale('ar'),
              Locale('en'),
              Locale('fr'),
              Locale('nl'),
              Locale('es'),
              Locale('tr'),
              Locale('id'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppThemes.getTheme(appState.currentTheme),
            builder: (context, child) {
              return Directionality(
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                child: child!,
              );
            },
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
