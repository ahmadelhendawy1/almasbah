/// App Localizations
/// Centralized localization for all UI strings
/// Supports: Arabic (ar), English (en), French (fr), Dutch (nl), Spanish (es), Turkish (tr), Indonesian (id)
library;

class AppLocalizations {
  final String locale;

  AppLocalizations(this.locale);

  static const List<String> supportedLocales = [
    'ar',
    'en',
    'fr',
    'nl',
    'es',
    'tr',
    'id',
  ];

  static const Map<String, String> localeNames = {
    'ar': 'العربية',
    'en': 'English',
    'fr': 'Français',
    'nl': 'Nederlands',
    'es': 'Español',
    'tr': 'Türkçe',
    'id': 'Bahasa',
  };

  // Get localized string
  String get(String key) {
    return _localizedStrings[locale]?[key] ??
        _localizedStrings['en']?[key] ??
        key;
  }

  // All localized strings
  static const Map<String, Map<String, String>> _localizedStrings = {
    // Arabic (Default)
    'ar': {
      // v2.2
      'qibla': 'القبلة',
      'searchCity': 'ابحث عن مدينتك أو دولتك...',
      'cityNotFound': 'لم نجد المدينة — استخدم تحديد الموقع بالـ GPS بالأعلى',
      'detectLocation': 'تحديد موقعي (GPS)',
      'timeSettings': 'ضبط المواقيت',
      'summerWinter': 'التوقيت الصيفي / الشتوي',
      'autoFromPhone': 'تلقائي (حسب ساعة الهاتف)',
      'plusHour': 'تقديم ساعة (+1)',
      'minusHour': 'تأخير ساعة (-1)',
      'autoByLocation': 'تلقائي حسب الموقع',
      // v2.0
      'afterPrayerAzkarReminder': 'تذكير بأذكار بعد الصلاة',
      'alertAtPrayer': 'تنبيه عند دخول وقت الصلاة',
      'allow': 'سماح',
      'apply': 'تطبيق',
      'barakAllah': 'بارك الله فيك',
      'batteryHint': 'لو التنبيهات بتتأخر: استثنِ التطبيق من توفير البطارية',
      'beforePrayer': 'تنبيه قبل الصلاة',
      'calcMethod': 'طريقة الحساب',
      'chooseCity': 'اختر مدينتك',
      'customTarget': 'تخصيص العدد',
      'dailyReminder': 'تذكير يومي بالورد (12 ظهرًا)',
      'edit': 'تعديل',
      'every': 'التذكير كل',
      'exactAlarmWarning': 'التنبيهات الدقيقة غير مسموحة؛ قد تتأخر التذكيرات بضع دقائق',
      'fromHour': 'من الساعة',
      'homeWidgets': 'أدوات الشاشة الرئيسية',
      'hour1': 'ساعة',
      'hour2': 'ساعتين',
      'hour3': '3 ساعات',
      'hour4': '4 ساعات',
      'minutes': 'دقيقة',
      'navPrayer': 'الصلاة',
      'nextPrayer': 'الصلاة القادمة',
      'off': 'إيقاف',
      'open': 'فتح',
      'originalCount': 'العدد الوارد في السنة',
      'prayerAlerts': 'تنبيهات الصلاة',
      'resetZikr': 'تصفير',
      'salawatReminder': 'تذكير صوتي «صلِّ على محمد ﷺ»',
      'salawatSection': 'الصلاة على النبي ﷺ',
      'save': 'حفظ',
      'searchHint': 'ابحث في الأذكار والأدعية...',
      'sendToOrb': 'إرسال للمسبحة',
      'silent': 'بدون صوت',
      'sleepReminder': 'أذكار النوم',
      'tapToCount': 'اضغط للعد',
      'tapToCountHint': 'اضغط على أي ذكر لتعدّه مباشرة، أو أرسله للمسبحة 📿',
      'testSalawat': 'جرّب التذكير الآن',
      'toHour': 'إلى الساعة',
      'virtue': 'فضل الذكر',
      'voice': 'الصوت',
      'widgetHint': 'أو اضغط مطولًا على الشاشة الرئيسية ← الأدوات (Widgets) ← مسبحتي',
      'widgetManualHint': 'المشغّل لا يدعم الإضافة التلقائية؛ أضف الأداة يدويًا من قائمة الأدوات',
      'widgetOrb': 'مسبحة سريعة',
      'widgetPrayer': 'مواقيت الصلاة',
      'widgetReminder': 'تذكير وآية',
      'zikrText': 'نص الذكر',
      // App
      'appName': 'مسبحتي',
      'appDescription': 'تطبيق المسبحة الإلكترونية\nلعد الأذكار والأدعية',

      // Navigation
      'navCounter': 'التسبيح',
      'navLibrary': 'المكتبة',
      'navSettings': 'الإعدادات',

      // Home Screen
      'resetCounter': 'تصفير العداد',
      'resetConfirm': 'هل تريد تصفير العداد الحالي؟',
      'confirm': 'تأكيد',
      'cancel': 'إلغاء',
      'completedPraise': 'تم بحمد الله',

      // Library Screen
      'libraryTitle': 'مكتبة الأذكار',
      'allCategory': 'الكل',
      'customCategory': 'المخصص',
      'addCustomZikr': 'أضف ذكراً مخصصاً...',
      'targetHint': 'العدد (مثال: 100)',
      'add': 'إضافة',
      'addedSuccess': '✅ تمت الإضافة',
      'enterZikrText': 'أدخل نص الذكر',
      'noAzkarInCategory': 'لا توجد أذكار في هذه الفئة',
      'delete': 'حذف',
      'deleteConfirm': 'هل تريد حذف هذا الذكر؟',
      'deleted': 'تم الحذف',

      // Settings Screen
      'settingsTitle': 'الإعدادات',
      'controlSection': 'التحكم',
      'reset': 'إعادة تعيين',
      'clearAll': 'مسح الكل',
      'next': 'التالي',
      'clearAllConfirm': 'مسح جميع العدادات؟',
      'clearAllDesc': 'سيتم مسح جميع تقدمك في الأذكار',
      'clear': 'مسح',
      'resetDone': '🔄 تم إعادة التعيين',
      'clearedAll': '🗑️ تم مسح الكل',

      // Notifications Section
      'notificationsSection': 'التنبيهات',
      'morningReminder': 'تذكير أذكار الصباح',
      'eveningReminder': 'تذكير أذكار المساء',
      'testNotification': 'تجربة الإشعارات الآن',
      'testNotificationSent': '🔔 سيتم إرسال إشعار تجريبي الآن...',

      // General Settings
      'generalSection': 'عام',
      'vibration': 'الاهتزاز',
      'sound': 'الصوت',

      // Theme Section
      'themeSection': 'المظهر',

      // Language Section
      'languageSection': 'اللغة',
      'selectLanguage': 'اختر اللغة',

      // About
      'version': 'الإصدار',
      'copyright': '© 2026 AI4EduTech',

      // Notification Messages
      'morningAzkarTitle': 'أذكار الصباح',
      'morningAzkarBody': 'حان وقت أذكار الصباح، نور يومك بذكر الله',
      'eveningAzkarTitle': 'أذكار المساء',
      'eveningAzkarBody': 'حان وقت أذكار المساء، اختم يومك بذكر الله',
      'dailyReminderTitle': 'تذكير يومي',
      'dailyReminderBody': 'هل قرأت أذكارك اليوم؟',
      'testNotificationTitle': 'تجربة الإشعارات',
      'testNotificationBody':
          'هذا إشعار تجريبي من تطبيق مسبحتي. الإشعارات تعمل بنجاح!',
    },

    // English
    'en': {
      // v2.2
      'qibla': 'Qibla',
      'searchCity': 'Search your city or country...',
      'cityNotFound': 'City not found — use GPS detection above',
      'detectLocation': 'Detect my location (GPS)',
      'timeSettings': 'Time settings',
      'summerWinter': 'Summer / winter time',
      'autoFromPhone': 'Auto (phone clock)',
      'plusHour': '+1 hour',
      'minusHour': '-1 hour',
      'autoByLocation': 'Auto by location',
      // v2.0
      'afterPrayerAzkarReminder': 'After-prayer azkar reminder',
      'alertAtPrayer': 'Alert at prayer time',
      'allow': 'Allow',
      'apply': 'Apply',
      'barakAllah': 'Barak Allahu feek',
      'batteryHint': 'If reminders are late, exclude the app from battery saving',
      'beforePrayer': 'Alert before prayer',
      'calcMethod': 'Calculation method',
      'chooseCity': 'Choose your city',
      'customTarget': 'Custom count',
      'dailyReminder': 'Daily wird reminder (12 PM)',
      'edit': 'Edit',
      'every': 'Remind every',
      'exactAlarmWarning': 'Exact alarms are not allowed; reminders may be a few minutes late',
      'fromHour': 'From',
      'homeWidgets': 'Home-screen widgets',
      'hour1': '1 hour',
      'hour2': '2 hours',
      'hour3': '3 hours',
      'hour4': '4 hours',
      'minutes': 'min',
      'navPrayer': 'Prayer',
      'nextPrayer': 'Next prayer',
      'off': 'Off',
      'open': 'Open',
      'originalCount': 'Count in the Sunnah',
      'prayerAlerts': 'Prayer alerts',
      'resetZikr': 'Reset',
      'salawatReminder': 'Voice reminder: Salli ala Muhammad ﷺ',
      'salawatSection': 'Salawat on the Prophet ﷺ',
      'save': 'Save',
      'searchHint': 'Search azkar and duas...',
      'sendToOrb': 'Send to counter',
      'silent': 'Silent',
      'sleepReminder': 'Sleep azkar',
      'tapToCount': 'Tap to count',
      'tapToCountHint': 'Tap any zikr to count it here, or send it to the counter 📿',
      'testSalawat': 'Test reminder now',
      'toHour': 'To',
      'virtue': 'Virtue',
      'voice': 'Voice',
      'widgetHint': 'Or long-press your home screen → Widgets → Al-Masbah',
      'widgetManualHint': 'Your launcher cannot pin automatically; add the widget from the widgets list',
      'widgetOrb': 'Quick tasbeeh',
      'widgetPrayer': 'Prayer times',
      'widgetReminder': 'Reminder & verse',
      'zikrText': 'Zikr text',
      'appName': 'My Tasbih',
      'appDescription': 'Digital Tasbih Counter\nFor Azkar and Supplications',

      'navCounter': 'Counter',
      'navLibrary': 'Library',
      'navSettings': 'Settings',

      'resetCounter': 'Reset Counter',
      'resetConfirm': 'Do you want to reset the current counter?',
      'confirm': 'Confirm',
      'cancel': 'Cancel',
      'completedPraise': 'Completed, Praise be to Allah',

      'libraryTitle': 'Azkar Library',
      'allCategory': 'All',
      'customCategory': 'Custom',
      'addCustomZikr': 'Add custom zikr...',
      'targetHint': 'Count (e.g., 100)',
      'add': 'Add',
      'addedSuccess': '✅ Added successfully',
      'enterZikrText': 'Enter zikr text',
      'noAzkarInCategory': 'No azkar in this category',
      'delete': 'Delete',
      'deleteConfirm': 'Do you want to delete this zikr?',
      'deleted': 'Deleted',

      'settingsTitle': 'Settings',
      'controlSection': 'Controls',
      'reset': 'Reset',
      'clearAll': 'Clear All',
      'next': 'Next',
      'clearAllConfirm': 'Clear all counters?',
      'clearAllDesc': 'All your progress will be deleted',
      'clear': 'Clear',
      'resetDone': '🔄 Reset done',
      'clearedAll': '🗑️ All cleared',

      'notificationsSection': 'Notifications',
      'morningReminder': 'Morning Azkar Reminder',
      'eveningReminder': 'Evening Azkar Reminder',
      'testNotification': 'Test Notifications Now',
      'testNotificationSent': '🔔 Sending test notification...',

      'generalSection': 'General',
      'vibration': 'Vibration',
      'sound': 'Sound',

      'themeSection': 'Appearance',

      'languageSection': 'Language',
      'selectLanguage': 'Select Language',

      'version': 'Version',
      'copyright': '© 2026 AI4EduTech',

      'morningAzkarTitle': 'Morning Azkar',
      'morningAzkarBody':
          'Time for morning azkar. Start your day with remembrance of Allah.',
      'eveningAzkarTitle': 'Evening Azkar',
      'eveningAzkarBody':
          'Time for evening azkar. End your day with remembrance of Allah.',
      'dailyReminderTitle': 'Daily Reminder',
      'dailyReminderBody': 'Have you recited your azkar today?',
      'testNotificationTitle': 'Test Notification',
      'testNotificationBody':
          'This is a test notification from My Tasbih. Notifications are working!',
    },

    // French
    'fr': {
      'appName': 'Mon Tasbih',
      'appDescription':
          'Compteur de Tasbih Numérique\nPour les Azkar et Invocations',

      'navCounter': 'Tasbih',
      'navLibrary': 'Azkar',
      'navSettings': 'Réglages',

      'resetCounter': 'Réinitialiser',
      'resetConfirm': 'Voulez-vous réinitialiser le compteur?',
      'confirm': 'Confirmer',
      'cancel': 'Annuler',
      'completedPraise': 'Terminé, Louange à Allah',

      'libraryTitle': 'Bibliothèque Azkar',
      'allCategory': 'Tout',
      'customCategory': 'Personnalisé',
      'addCustomZikr': 'Ajouter un zikr...',
      'targetHint': 'Nombre (ex: 100)',
      'add': 'Ajouter',
      'addedSuccess': '✅ Ajouté avec succès',
      'enterZikrText': 'Entrez le texte du zikr',
      'noAzkarInCategory': 'Aucun azkar dans cette catégorie',
      'delete': 'Supprimer',
      'deleteConfirm': 'Voulez-vous supprimer ce zikr?',
      'deleted': 'Supprimé',

      'settingsTitle': 'Paramètres',
      'controlSection': 'Contrôles',
      'reset': 'Réinitialiser',
      'clearAll': 'Tout effacer',
      'next': 'Suivant',
      'clearAllConfirm': 'Effacer tous les compteurs?',
      'clearAllDesc': 'Toute votre progression sera supprimée',
      'clear': 'Effacer',
      'resetDone': '🔄 Réinitialisé',
      'clearedAll': '🗑️ Tout effacé',

      'notificationsSection': 'Notifications',
      'morningReminder': 'Rappel Azkar du Matin',
      'eveningReminder': 'Rappel Azkar du Soir',
      'testNotification': 'Tester les Notifications',
      'testNotificationSent': '🔔 Envoi de la notification...',

      'generalSection': 'Général',
      'vibration': 'Vibration',
      'sound': 'Son',

      'themeSection': 'Apparence',

      'languageSection': 'Langue',
      'selectLanguage': 'Choisir la Langue',

      'version': 'Version',
      'copyright': '© 2026 AI4EduTech',

      'morningAzkarTitle': 'Azkar du Matin',
      'morningAzkarBody':
          "L'heure des azkar du matin. Commencez votre journée avec le dhikr.",
      'eveningAzkarTitle': 'Azkar du Soir',
      'eveningAzkarBody':
          "L'heure des azkar du soir. Terminez votre journée avec le dhikr.",
      'dailyReminderTitle': 'Rappel Quotidien',
      'dailyReminderBody': "Avez-vous récité vos azkar aujourd'hui?",
      'testNotificationTitle': 'Test de Notification',
      'testNotificationBody':
          'Ceci est une notification test de Mon Tasbih. Les notifications fonctionnent!',
    },

    // Dutch
    'nl': {
      'appName': 'Mijn Tasbih',
      'appDescription': 'Digitale Tasbih Teller\nVoor Azkar en Smeekbeden',

      'navCounter': 'Teller',
      'navLibrary': 'Bibliotheek',
      'navSettings': 'Instellingen',

      'resetCounter': 'Resetten',
      'resetConfirm': 'Wilt u de teller resetten?',
      'confirm': 'Bevestigen',
      'cancel': 'Annuleren',
      'completedPraise': 'Voltooid, Alle lof aan Allah',

      'libraryTitle': 'Azkar Bibliotheek',
      'allCategory': 'Alles',
      'customCategory': 'Aangepast',
      'addCustomZikr': 'Zikr toevoegen...',
      'targetHint': 'Aantal (bijv. 100)',
      'add': 'Toevoegen',
      'addedSuccess': '✅ Succesvol toegevoegd',
      'enterZikrText': 'Voer zikr tekst in',
      'noAzkarInCategory': 'Geen azkar in deze categorie',
      'delete': 'Verwijderen',
      'deleteConfirm': 'Wilt u deze zikr verwijderen?',
      'deleted': 'Verwijderd',

      'settingsTitle': 'Instellingen',
      'controlSection': 'Bediening',
      'reset': 'Resetten',
      'clearAll': 'Alles wissen',
      'next': 'Volgende',
      'clearAllConfirm': 'Alle tellers wissen?',
      'clearAllDesc': 'Al uw voortgang wordt verwijderd',
      'clear': 'Wissen',
      'resetDone': '🔄 Gereset',
      'clearedAll': '🗑️ Alles gewist',

      'notificationsSection': 'Meldingen',
      'morningReminder': 'Ochtend Azkar Herinnering',
      'eveningReminder': 'Avond Azkar Herinnering',
      'testNotification': 'Test Meldingen Nu',
      'testNotificationSent': '🔔 Test melding verzenden...',

      'generalSection': 'Algemeen',
      'vibration': 'Trillen',
      'sound': 'Geluid',

      'themeSection': 'Uiterlijk',

      'languageSection': 'Taal',
      'selectLanguage': 'Selecteer Taal',

      'version': 'Versie',
      'copyright': '© 2026 AI4EduTech',

      'morningAzkarTitle': 'Ochtend Azkar',
      'morningAzkarBody': 'Tijd voor ochtend azkar. Begin uw dag met dhikr.',
      'eveningAzkarTitle': 'Avond Azkar',
      'eveningAzkarBody': 'Tijd voor avond azkar. Eindig uw dag met dhikr.',
      'dailyReminderTitle': 'Dagelijkse Herinnering',
      'dailyReminderBody': 'Heeft u vandaag uw azkar gereciteerd?',
      'testNotificationTitle': 'Test Melding',
      'testNotificationBody':
          'Dit is een test melding van Mijn Tasbih. Meldingen werken!',
    },

    // Spanish
    'es': {
      'appName': 'Mi Tasbih',
      'appDescription': 'Contador de Tasbih Digital\nPara Azkar y Súplicas',

      'navCounter': 'Contador',
      'navLibrary': 'Biblioteca',
      'navSettings': 'Ajustes',

      'resetCounter': 'Reiniciar',
      'resetConfirm': '¿Desea reiniciar el contador?',
      'confirm': 'Confirmar',
      'cancel': 'Cancelar',
      'completedPraise': 'Completado, Alabado sea Allah',

      'libraryTitle': 'Biblioteca de Azkar',
      'allCategory': 'Todo',
      'customCategory': 'Personalizado',
      'addCustomZikr': 'Añadir zikr...',
      'targetHint': 'Cantidad (ej: 100)',
      'add': 'Añadir',
      'addedSuccess': '✅ Añadido con éxito',
      'enterZikrText': 'Ingrese el texto del zikr',
      'noAzkarInCategory': 'No hay azkar en esta categoría',
      'delete': 'Eliminar',
      'deleteConfirm': '¿Desea eliminar este zikr?',
      'deleted': 'Eliminado',

      'settingsTitle': 'Ajustes',
      'controlSection': 'Controles',
      'reset': 'Reiniciar',
      'clearAll': 'Borrar todo',
      'next': 'Siguiente',
      'clearAllConfirm': '¿Borrar todos los contadores?',
      'clearAllDesc': 'Todo su progreso será eliminado',
      'clear': 'Borrar',
      'resetDone': '🔄 Reiniciado',
      'clearedAll': '🗑️ Todo borrado',

      'notificationsSection': 'Notificaciones',
      'morningReminder': 'Recordatorio Azkar Mañana',
      'eveningReminder': 'Recordatorio Azkar Tarde',
      'testNotification': 'Probar Notificaciones',
      'testNotificationSent': '🔔 Enviando notificación...',

      'generalSection': 'General',
      'vibration': 'Vibración',
      'sound': 'Sonido',

      'themeSection': 'Apariencia',

      'languageSection': 'Idioma',
      'selectLanguage': 'Seleccionar Idioma',

      'version': 'Versión',
      'copyright': '© 2026 AI4EduTech',

      'morningAzkarTitle': 'Azkar de la Mañana',
      'morningAzkarBody':
          'Hora del azkar matutino. Comienza tu día con el recuerdo de Allah.',
      'eveningAzkarTitle': 'Azkar de la Tarde',
      'eveningAzkarBody':
          'Hora del azkar vespertino. Termina tu día con el recuerdo de Allah.',
      'dailyReminderTitle': 'Recordatorio Diario',
      'dailyReminderBody': '¿Has recitado tus azkar hoy?',
      'testNotificationTitle': 'Notificación de Prueba',
      'testNotificationBody':
          'Esta es una notificación de prueba de Mi Tasbih. ¡Las notificaciones funcionan!',
    },

    // Turkish
    'tr': {
      'appName': 'Tesbiham',
      'appDescription': 'Dijital Tespih Sayacı\nZikir ve Dualar için',

      'navCounter': 'Sayaç',
      'navLibrary': 'Kütüphane',
      'navSettings': 'Ayarlar',

      'resetCounter': 'Sıfırla',
      'resetConfirm': 'Sayacı sıfırlamak istiyor musunuz?',
      'confirm': 'Onayla',
      'cancel': 'İptal',
      'completedPraise': 'Tamamlandı, Elhamdülillah',

      'libraryTitle': 'Zikir Kütüphanesi',
      'allCategory': 'Tümü',
      'customCategory': 'Özel',
      'addCustomZikr': 'Zikir ekle...',
      'targetHint': 'Sayı (örn: 100)',
      'add': 'Ekle',
      'addedSuccess': '✅ Başarıyla eklendi',
      'enterZikrText': 'Zikir metnini girin',
      'noAzkarInCategory': 'Bu kategoride zikir yok',
      'delete': 'Sil',
      'deleteConfirm': 'Bu zikri silmek istiyor musunuz?',
      'deleted': 'Silindi',

      'settingsTitle': 'Ayarlar',
      'controlSection': 'Kontroller',
      'reset': 'Sıfırla',
      'clearAll': 'Tümünü Sil',
      'next': 'Sonraki',
      'clearAllConfirm': 'Tüm sayaçları sil?',
      'clearAllDesc': 'Tüm ilerlemeniz silinecek',
      'clear': 'Sil',
      'resetDone': '🔄 Sıfırlandı',
      'clearedAll': '🗑️ Tümü silindi',

      'notificationsSection': 'Bildirimler',
      'morningReminder': 'Sabah Zikri Hatırlatıcı',
      'eveningReminder': 'Akşam Zikri Hatırlatıcı',
      'testNotification': 'Bildirimleri Test Et',
      'testNotificationSent': '🔔 Test bildirimi gönderiliyor...',

      'generalSection': 'Genel',
      'vibration': 'Titreşim',
      'sound': 'Ses',

      'themeSection': 'Görünüm',

      'languageSection': 'Dil',
      'selectLanguage': 'Dil Seçin',

      'version': 'Sürüm',
      'copyright': '© 2026 AI4EduTech',

      'morningAzkarTitle': 'Sabah Zikri',
      'morningAzkarBody': 'Sabah zikri vakti. Gününe Allah\'ı anarak başla.',
      'eveningAzkarTitle': 'Akşam Zikri',
      'eveningAzkarBody': 'Akşam zikri vakti. Gününü Allah\'ı anarak bitir.',
      'dailyReminderTitle': 'Günlük Hatırlatma',
      'dailyReminderBody': 'Bugün zikirlerini okudun mu?',
      'testNotificationTitle': 'Test Bildirimi',
      'testNotificationBody':
          'Bu Tesbiham uygulamasından bir test bildirimidir. Bildirimler çalışıyor!',
    },

    // Indonesian
    'id': {
      'appName': 'Tasbih Saya',
      'appDescription': 'Penghitung Tasbih Digital\nUntuk Dzikir dan Doa',

      'navCounter': 'Hitung',
      'navLibrary': 'Koleksi',
      'navSettings': 'Atur',

      'resetCounter': 'Reset',
      'resetConfirm': 'Ingin mereset penghitung?',
      'confirm': 'Konfirmasi',
      'cancel': 'Batal',
      'completedPraise': 'Selesai, Alhamdulillah',

      'libraryTitle': 'Perpustakaan Dzikir',
      'allCategory': 'Semua',
      'customCategory': 'Kustom',
      'addCustomZikr': 'Tambah dzikir...',
      'targetHint': 'Jumlah (cth: 100)',
      'add': 'Tambah',
      'addedSuccess': '✅ Berhasil ditambahkan',
      'enterZikrText': 'Masukkan teks dzikir',
      'noAzkarInCategory': 'Tidak ada dzikir di kategori ini',
      'delete': 'Hapus',
      'deleteConfirm': 'Ingin menghapus dzikir ini?',
      'deleted': 'Dihapus',

      'settingsTitle': 'Pengaturan',
      'controlSection': 'Kontrol',
      'reset': 'Reset',
      'clearAll': 'Hapus Semua',
      'next': 'Berikutnya',
      'clearAllConfirm': 'Hapus semua penghitung?',
      'clearAllDesc': 'Semua progres akan dihapus',
      'clear': 'Hapus',
      'resetDone': '🔄 Berhasil direset',
      'clearedAll': '🗑️ Semua dihapus',

      'notificationsSection': 'Notifikasi',
      'morningReminder': 'Pengingat Dzikir Pagi',
      'eveningReminder': 'Pengingat Dzikir Sore',
      'testNotification': 'Tes Notifikasi',
      'testNotificationSent': '🔔 Mengirim notifikasi tes...',

      'generalSection': 'Umum',
      'vibration': 'Getar',
      'sound': 'Suara',

      'themeSection': 'Tampilan',

      'languageSection': 'Bahasa',
      'selectLanguage': 'Pilih Bahasa',

      'version': 'Versi',
      'copyright': '© 2026 AI4EduTech',

      'morningAzkarTitle': 'Dzikir Pagi',
      'morningAzkarBody':
          'Waktunya dzikir pagi. Mulai harimu dengan mengingat Allah.',
      'eveningAzkarTitle': 'Dzikir Sore',
      'eveningAzkarBody':
          'Waktunya dzikir sore. Akhiri harimu dengan mengingat Allah.',
      'dailyReminderTitle': 'Pengingat Harian',
      'dailyReminderBody': 'Sudahkah kamu membaca dzikir hari ini?',
      'testNotificationTitle': 'Notifikasi Tes',
      'testNotificationBody':
          'Ini adalah notifikasi tes dari Tasbih Saya. Notifikasi berfungsi!',
    },
  };
}
