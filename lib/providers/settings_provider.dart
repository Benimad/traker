import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketflow/core/constants/app_constants.dart';
import 'package:pocketflow/repositories/settings_repository.dart';
import 'package:pocketflow/services/notification_service.dart';

/// Immutable snapshot of user preferences.
class AppSettings {
  final ThemeMode themeMode;

  /// Custom accent seed color; null means "use dynamic / default colors".
  final int? accentColor;
  final String currencyCode;
  final bool onboardingDone;
  final bool dailyReminder;
  final TimeOfDay dailyReminderTime;
  final bool monthlyBudgetReminder;
  final bool premiumThemesUnlocked;
  final int exportCount;

  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.accentColor,
    this.currencyCode = 'USD',
    this.onboardingDone = false,
    this.dailyReminder = false,
    this.dailyReminderTime = const TimeOfDay(hour: 20, minute: 0),
    this.monthlyBudgetReminder = false,
    this.premiumThemesUnlocked = false,
    this.exportCount = 0,
  });

  AppSettings copyWith({
    ThemeMode? themeMode,
    int? accentColor,
    bool clearAccentColor = false,
    String? currencyCode,
    bool? onboardingDone,
    bool? dailyReminder,
    TimeOfDay? dailyReminderTime,
    bool? monthlyBudgetReminder,
    bool? premiumThemesUnlocked,
    int? exportCount,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      accentColor:
          clearAccentColor ? null : (accentColor ?? this.accentColor),
      currencyCode: currencyCode ?? this.currencyCode,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      dailyReminder: dailyReminder ?? this.dailyReminder,
      dailyReminderTime: dailyReminderTime ?? this.dailyReminderTime,
      monthlyBudgetReminder:
          monthlyBudgetReminder ?? this.monthlyBudgetReminder,
      premiumThemesUnlocked:
          premiumThemesUnlocked ?? this.premiumThemesUnlocked,
      exportCount: exportCount ?? this.exportCount,
    );
  }
}

/// Loads settings from Hive and persists every change.
class SettingsNotifier extends StateNotifier<AppSettings> {
  final SettingsRepository _repo;

  SettingsNotifier(this._repo) : super(const AppSettings()) {
    _load();
  }

  void _load() {
    final themeName =
        _repo.read<String>(AppConstants.keyThemeMode, 'system');
    state = AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (m) => m.name == themeName,
        orElse: () => ThemeMode.system,
      ),
      accentColor: _repo.read<int?>(AppConstants.keyAccentColor, null),
      currencyCode: _repo.read<String>(AppConstants.keyCurrencyCode, 'USD'),
      onboardingDone: _repo.read<bool>(AppConstants.keyOnboardingDone, false),
      dailyReminder: _repo.read<bool>(AppConstants.keyDailyReminder, false),
      dailyReminderTime: TimeOfDay(
        hour: _repo.read<int>(AppConstants.keyDailyReminderHour, 20),
        minute: _repo.read<int>(AppConstants.keyDailyReminderMinute, 0),
      ),
      monthlyBudgetReminder:
          _repo.read<bool>(AppConstants.keyMonthlyBudgetReminder, false),
      premiumThemesUnlocked:
          _repo.read<bool>(AppConstants.keyPremiumThemes, false),
      exportCount: _repo.read<int>(AppConstants.keyExportCount, 0),
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _repo.write(AppConstants.keyThemeMode, mode.name);
  }

  Future<void> setAccentColor(int? colorValue) async {
    state = colorValue == null
        ? state.copyWith(clearAccentColor: true)
        : state.copyWith(accentColor: colorValue);
    await _repo.write(AppConstants.keyAccentColor, colorValue);
  }

  Future<void> setCurrency(String code) async {
    state = state.copyWith(currencyCode: code);
    await _repo.write(AppConstants.keyCurrencyCode, code);
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingDone: true);
    await _repo.write(AppConstants.keyOnboardingDone, true);
  }

  Future<void> setDailyReminder(bool enabled, {TimeOfDay? time}) async {
    final reminderTime = time ?? state.dailyReminderTime;
    state =
        state.copyWith(dailyReminder: enabled, dailyReminderTime: reminderTime);
    await _repo.write(AppConstants.keyDailyReminder, enabled);
    await _repo.write(AppConstants.keyDailyReminderHour, reminderTime.hour);
    await _repo.write(
        AppConstants.keyDailyReminderMinute, reminderTime.minute);

    if (enabled) {
      await NotificationService.instance.requestPermissions();
      await NotificationService.instance.scheduleDailyReminder(
        hour: reminderTime.hour,
        minute: reminderTime.minute,
      );
    } else {
      await NotificationService.instance.cancelDailyReminder();
    }
  }

  Future<void> setMonthlyBudgetReminder(bool enabled) async {
    state = state.copyWith(monthlyBudgetReminder: enabled);
    await _repo.write(AppConstants.keyMonthlyBudgetReminder, enabled);
    if (enabled) {
      await NotificationService.instance.requestPermissions();
      await NotificationService.instance.scheduleMonthlyBudgetReminder();
    } else {
      await NotificationService.instance.cancelMonthlyBudgetReminder();
    }
  }

  Future<void> unlockPremiumThemes() async {
    state = state.copyWith(premiumThemesUnlocked: true);
    await _repo.write(AppConstants.keyPremiumThemes, true);
  }

  Future<void> incrementExportCount() async {
    state = state.copyWith(exportCount: state.exportCount + 1);
    await _repo.write(AppConstants.keyExportCount, state.exportCount);
  }

  /// Re-reads everything from Hive (used after a backup restore).
  void reload() => _load();
}

final settingsRepositoryProvider =
    Provider<SettingsRepository>((ref) => const SettingsRepository());

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier(ref.watch(settingsRepositoryProvider));
});

/// Convenience selectors.
final themeModeProvider =
    Provider<ThemeMode>((ref) => ref.watch(settingsProvider).themeMode);

final currencyProvider =
    Provider<String>((ref) => ref.watch(settingsProvider).currencyCode);
