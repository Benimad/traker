/// Application-wide constants: Hive box names, settings keys,
/// ad configuration, payment methods and supported currencies.
class AppConstants {
  AppConstants._();

  // ---- Hive boxes ----
  static const String transactionsBox = 'transactions';
  static const String categoriesBox = 'categories';
  static const String budgetsBox = 'budgets';
  static const String goalsBox = 'goals';
  static const String settingsBox = 'settings';

  // ---- Settings keys ----
  static const String keyThemeMode = 'themeMode';
  static const String keyAccentColor = 'accentColor';
  static const String keyUseDynamicColor = 'useDynamicColor';
  static const String keyCurrencyCode = 'currencyCode';
  static const String keyOnboardingDone = 'onboardingDone';
  static const String keyDailyReminder = 'dailyReminder';
  static const String keyDailyReminderHour = 'dailyReminderHour';
  static const String keyDailyReminderMinute = 'dailyReminderMinute';
  static const String keyMonthlyBudgetReminder = 'monthlyBudgetReminder';
  static const String keyPremiumThemes = 'premiumThemesUnlocked';
  static const String keyExportCount = 'exportCount';

  // ---- AdMob (Google sample ad units — replace before release) ----
  static const String bannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String interstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String rewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  /// An interstitial is considered once every [actionsPerInterstitial]
  /// meaningful actions, and never more often than [interstitialCooldown].
  static const int actionsPerInterstitial = 5;
  static const Duration interstitialCooldown = Duration(minutes: 3);

  /// Free PDF/CSV exports before a rewarded ad is required.
  static const int freeExportLimit = 3;

  // ---- Payment methods ----
  static const List<String> paymentMethods = [
    'Cash',
    'Card',
    'Bank Transfer',
    'Digital Wallet',
  ];

  // ---- Currencies: code -> symbol ----
  static const List<CurrencyInfo> currencies = [
    CurrencyInfo('USD', r'$', 'US Dollar'),
    CurrencyInfo('EUR', '€', 'Euro'),
    CurrencyInfo('GBP', '£', 'British Pound'),
    CurrencyInfo('MAD', 'MAD ', 'Moroccan Dirham'),
    CurrencyInfo('AED', 'AED ', 'UAE Dirham'),
    CurrencyInfo('SAR', 'SAR ', 'Saudi Riyal'),
    CurrencyInfo('EGP', 'E£', 'Egyptian Pound'),
    CurrencyInfo('JPY', '¥', 'Japanese Yen'),
    CurrencyInfo('CNY', 'CN¥', 'Chinese Yuan'),
    CurrencyInfo('INR', '₹', 'Indian Rupee'),
    CurrencyInfo('CAD', r'C$', 'Canadian Dollar'),
    CurrencyInfo('AUD', r'A$', 'Australian Dollar'),
    CurrencyInfo('CHF', 'CHF ', 'Swiss Franc'),
    CurrencyInfo('TRY', '₺', 'Turkish Lira'),
    CurrencyInfo('BRL', r'R$', 'Brazilian Real'),
    CurrencyInfo('NGN', '₦', 'Nigerian Naira'),
  ];

  static CurrencyInfo currencyByCode(String code) {
    return currencies.firstWhere(
      (c) => c.code == code,
      orElse: () => currencies.first,
    );
  }
}

/// Immutable description of a supported currency.
class CurrencyInfo {
  final String code;
  final String symbol;
  final String name;

  const CurrencyInfo(this.code, this.symbol, this.name);
}
