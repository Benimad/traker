import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketflow/core/constants/app_constants.dart';
import 'package:pocketflow/providers/budget_provider.dart';
import 'package:pocketflow/providers/category_provider.dart';
import 'package:pocketflow/providers/goal_provider.dart';
import 'package:pocketflow/providers/settings_provider.dart';
import 'package:pocketflow/providers/transaction_provider.dart';
import 'package:pocketflow/services/ad_service.dart';
import 'package:pocketflow/services/backup_service.dart';
import 'package:share_plus/share_plus.dart';

/// Premium accent colors unlockable via a rewarded ad.
const List<(String, int)> _premiumAccents = [
  ('PocketFlow Blue (default)', 0),
  ('Emerald', 0xFF10B981),
  ('Sunset', 0xFFF97316),
  ('Rose', 0xFFE11D48),
  ('Ocean', 0xFF0EA5E9),
  ('Violet', 0xFF8B5CF6),
  ('Gold', 0xFFEAB308),
];

/// App preferences, notifications, data backup/restore and about section.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final currencyInfo = AppConstants.currencyByCode(settings.currencyCode);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          _sectionTitle(context, 'Appearance'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.dark_mode_rounded),
                  title: const Text('Theme'),
                  trailing: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    segments: const [
                      ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_rounded, size: 18)),
                      ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_rounded, size: 18)),
                      ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_rounded, size: 18)),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (selection) =>
                        notifier.setThemeMode(selection.first),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.palette_rounded),
                  title: const Text('Premium themes'),
                  subtitle: Text(settings.premiumThemesUnlocked
                      ? 'Unlocked — pick your accent color'
                      : 'Watch an ad to unlock accent colors'),
                  trailing: settings.premiumThemesUnlocked
                      ? null
                      : const Icon(Icons.lock_rounded, size: 18),
                  onTap: () => _onPremiumThemesTap(context, ref),
                ),
              ],
            ),
          ),
          _sectionTitle(context, 'General'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.currency_exchange_rounded),
                  title: const Text('Currency'),
                  subtitle:
                      Text('${currencyInfo.code} — ${currencyInfo.name}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showCurrencyPicker(context, ref),
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.language_rounded),
                  title: Text('Language'),
                  subtitle: Text('English'),
                ),
              ],
            ),
          ),
          _sectionTitle(context, 'Notifications'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_rounded),
                  title: const Text('Daily expense reminder'),
                  subtitle: Text(settings.dailyReminder
                      ? 'Every day at ${settings.dailyReminderTime.format(context)}'
                      : 'Off'),
                  value: settings.dailyReminder,
                  onChanged: (enabled) async {
                    if (enabled) {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: settings.dailyReminderTime,
                      );
                      if (time != null) {
                        await notifier.setDailyReminder(true, time: time);
                      }
                    } else {
                      await notifier.setDailyReminder(false);
                    }
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.event_repeat_rounded),
                  title: const Text('Monthly budget reminder'),
                  subtitle: const Text('1st of each month at 9:00'),
                  value: settings.monthlyBudgetReminder,
                  onChanged: (enabled) =>
                      notifier.setMonthlyBudgetReminder(enabled),
                ),
              ],
            ),
          ),
          _sectionTitle(context, 'Data'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.backup_rounded),
                  title: const Text('Backup data'),
                  subtitle: const Text('Export everything as JSON'),
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await BackupService.instance.exportBackup();
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(content: Text('Backup failed: $e')),
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('Restore data'),
                  subtitle: const Text('Import a PocketFlow JSON backup'),
                  onTap: () => _restore(context, ref),
                ),
              ],
            ),
          ),
          _sectionTitle(context, 'About'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.privacy_tip_rounded),
                  title: const Text('Privacy Policy'),
                  onTap: () => _showPrivacyPolicy(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.star_rounded),
                  title: const Text('Rate PocketFlow'),
                  subtitle: const Text('Enjoying the app? Leave a review!'),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            'Thank you! Rating opens the Play Store once published.')),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.share_rounded),
                  title: const Text('Share PocketFlow'),
                  onTap: () => SharePlus.instance.share(ShareParams(
                    text:
                        'Track your money offline with PocketFlow — a beautiful, private expense tracker!',
                  )),
                ),
                const Divider(height: 1),
                const AboutListTile(
                  icon: Icon(Icons.info_rounded),
                  applicationName: 'PocketFlow',
                  applicationVersion: '1.0.0',
                  applicationLegalese:
                      'Your data never leaves your device.\nNo account. No cloud. No analytics.',
                  child: Text('About'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }

  Future<void> _onPremiumThemesTap(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(settingsProvider);
    if (settings.premiumThemesUnlocked || !AdService.isSupported) {
      // Also unlocked implicitly on platforms without ads (dev/desktop).
      if (!settings.premiumThemesUnlocked) {
        await ref.read(settingsProvider.notifier).unlockPremiumThemes();
      }
      if (context.mounted) _showAccentPicker(context, ref);
      return;
    }

    final watch = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Unlock premium themes'),
        content: const Text(
            'Watch a short ad to permanently unlock all accent colors.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Watch Ad'),
          ),
        ],
      ),
    );
    if (watch != true) return;

    final shown = AdService.instance.showRewarded(onReward: () {
      ref.read(settingsProvider.notifier).unlockPremiumThemes();
    });
    if (!shown && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Ad not ready yet — please try again in a moment.')),
      );
    }
  }

  void _showAccentPicker(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final current = ref.read(settingsProvider).accentColor;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Accent color',
                  style: Theme.of(sheetContext)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (name, value) in _premiumAccents)
                    Tooltip(
                      message: name,
                      child: InkWell(
                        onTap: () {
                          ref
                              .read(settingsProvider.notifier)
                              .setAccentColor(value == 0 ? null : value);
                          Navigator.of(sheetContext).pop();
                        },
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: value == 0
                                ? const Color(0xFF2563EB)
                                : Color(value),
                            shape: BoxShape.circle,
                          ),
                          child: (value == 0 && current == null) ||
                                  current == value
                              ? const Icon(Icons.check_rounded,
                                  color: Colors.white)
                              : value == 0
                                  ? const Icon(Icons.auto_awesome_rounded,
                                      color: Colors.white, size: 18)
                                  : null,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'The default option follows Material You dynamic colors.',
                style: Theme.of(sheetContext).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showCurrencyPicker(BuildContext context, WidgetRef ref) async {
    final current = ref.read(settingsProvider).currencyCode;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Choose currency'),
        children: [
          RadioGroup<String>(
            groupValue: current,
            onChanged: (code) {
              if (code != null) {
                ref.read(settingsProvider.notifier).setCurrency(code);
              }
              Navigator.of(dialogContext).pop();
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final currency in AppConstants.currencies)
                  RadioListTile<String>(
                    value: currency.code,
                    title: Text('${currency.code} — ${currency.name}'),
                    secondary: Text(currency.symbol.trim(),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore data?'),
        content: const Text(
            'Restoring a backup replaces all current transactions, budgets and goals. This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final json = await BackupService.instance.pickBackupFile();
      if (json == null) return; // cancelled
      await BackupService.instance.restoreFromJson(json);

      // Refresh every provider from the restored boxes.
      ref.read(transactionsProvider.notifier).reload();
      ref.read(categoriesProvider.notifier).reload();
      ref.read(budgetsProvider.notifier).reload();
      ref.read(goalsProvider.notifier).reload();
      ref.read(settingsProvider.notifier).reload();

      messenger.showSnackBar(
        const SnackBar(content: Text('Backup restored successfully ✅')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Restore failed: $e')),
      );
    }
  }

  void _showPrivacyPolicy(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Text(
            'PocketFlow is an offline-first application.\n\n'
            '• All financial data is stored only on your device.\n'
            '• No account is required and no personal data is collected.\n'
            '• There is no cloud sync, no analytics and no tracking by the app.\n'
            '• Google AdMob serves ads and may process device data as described in Google\'s privacy policy.\n'
            '• Backups are files you create and control yourself.\n\n'
            'Deleting the app deletes all data.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
