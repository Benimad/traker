import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocketflow/models/category_model.dart';
import 'package:pocketflow/repositories/category_repository.dart';
import 'package:uuid/uuid.dart';

/// Keeps the category list in sync with Hive.
class CategoriesNotifier extends StateNotifier<List<CategoryModel>> {
  final CategoryRepository _repo;

  CategoriesNotifier(this._repo) : super(const []) {
    state = _repo.getAll();
  }

  Future<void> addCustom({
    required String name,
    required String iconKey,
    required int colorValue,
    required bool isIncome,
  }) async {
    final category = CategoryModel(
      id: const Uuid().v4(),
      name: name,
      iconKey: iconKey,
      colorValue: colorValue,
      isIncome: isIncome,
      isCustom: true,
    );
    await _repo.upsert(category);
    state = _repo.getAll();
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    state = _repo.getAll();
  }

  /// Re-reads from Hive (used after a backup restore).
  void reload() => state = _repo.getAll();
}

final categoryRepositoryProvider =
    Provider<CategoryRepository>((ref) => const CategoryRepository());

final categoriesProvider =
    StateNotifierProvider<CategoriesNotifier, List<CategoryModel>>((ref) {
  return CategoriesNotifier(ref.watch(categoryRepositoryProvider));
});

/// Quick lookup: category id -> model.
final categoriesByIdProvider = Provider<Map<String, CategoryModel>>((ref) {
  final categories = ref.watch(categoriesProvider);
  return {for (final c in categories) c.id: c};
});

final expenseCategoriesProvider = Provider<List<CategoryModel>>((ref) =>
    ref.watch(categoriesProvider).where((c) => !c.isIncome).toList());

final incomeCategoriesProvider = Provider<List<CategoryModel>>(
    (ref) => ref.watch(categoriesProvider).where((c) => c.isIncome).toList());
