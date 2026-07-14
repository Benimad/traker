import 'package:pocketflow/services/hive_service.dart';

/// Typed key-value access to the settings box.
class SettingsRepository {
  const SettingsRepository();

  T read<T>(String key, T fallback) =>
      HiveService.settings.get(key, defaultValue: fallback) as T;

  Future<void> write(String key, Object? value) =>
      HiveService.settings.put(key, value);
}
