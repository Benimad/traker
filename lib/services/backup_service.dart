import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pocketflow/models/budget_model.dart';
import 'package:pocketflow/models/category_model.dart';
import 'package:pocketflow/models/goal_model.dart';
import 'package:pocketflow/models/transaction_model.dart';
import 'package:pocketflow/services/hive_service.dart';
import 'package:share_plus/share_plus.dart';

/// Offline JSON backup & restore of every Hive box.
class BackupService {
  BackupService._();

  static final BackupService instance = BackupService._();

  static const int _backupVersion = 1;

  /// Serializes all data into a single JSON document.
  String buildBackupJson() {
    final data = {
      'app': 'PocketFlow',
      'version': _backupVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'transactions':
          HiveService.transactions.values.map((t) => t.toJson()).toList(),
      'categories':
          HiveService.categories.values.map((c) => c.toJson()).toList(),
      'budgets': HiveService.budgets.values.map((b) => b.toJson()).toList(),
      'goals': HiveService.goals.values.map((g) => g.toJson()).toList(),
      'settings': {
        for (final key in HiveService.settings.keys)
          key.toString(): HiveService.settings.get(key),
      },
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Writes the backup to a file and opens the share sheet.
  Future<void> exportBackup() async {
    final json = buildBackupJson();
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path,
        'pocketflow_backup_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.json'));
    await file.writeAsString(json);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'application/json')],
      subject: 'PocketFlow backup',
    ));
  }

  /// Lets the user pick a backup file. Returns null when cancelled.
  Future<String?> pickBackupFile() async {
    const typeGroup = XTypeGroup(label: 'JSON backup', extensions: ['json']);
    final file = await openFile(acceptedTypeGroups: [typeGroup]);
    if (file == null) return null;
    return file.readAsString();
  }

  /// Replaces all local data with the backup content.
  /// Throws [FormatException] when the file is not a valid backup.
  Future<void> restoreFromJson(String jsonString) async {
    final dynamic decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'PocketFlow') {
      throw const FormatException('Not a valid PocketFlow backup file.');
    }

    final transactions = (decoded['transactions'] as List<dynamic>? ?? [])
        .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final categories = (decoded['categories'] as List<dynamic>? ?? [])
        .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final budgets = (decoded['budgets'] as List<dynamic>? ?? [])
        .map((e) => BudgetModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final goals = (decoded['goals'] as List<dynamic>? ?? [])
        .map((e) => GoalModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final settings = decoded['settings'] as Map<String, dynamic>? ?? {};

    await HiveService.transactions.clear();
    await HiveService.transactions
        .putAll({for (final t in transactions) t.id: t});

    if (categories.isNotEmpty) {
      await HiveService.categories.clear();
      await HiveService.categories
          .putAll({for (final c in categories) c.id: c});
    }

    await HiveService.budgets.clear();
    await HiveService.budgets.putAll({for (final b in budgets) b.id: b});

    await HiveService.goals.clear();
    await HiveService.goals.putAll({for (final g in goals) g.id: g});

    for (final entry in settings.entries) {
      await HiveService.settings.put(entry.key, entry.value);
    }
  }
}
