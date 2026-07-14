import 'package:pocketflow/models/category_model.dart';
import 'package:pocketflow/services/hive_service.dart';

/// CRUD access to the categories box.
class CategoryRepository {
  const CategoryRepository();

  List<CategoryModel> getAll() => HiveService.categories.values.toList();

  Future<void> upsert(CategoryModel category) =>
      HiveService.categories.put(category.id, category);

  /// Custom categories can be removed; built-in ones cannot.
  Future<void> delete(String id) async {
    final category = HiveService.categories.get(id);
    if (category != null && category.isCustom) {
      await HiveService.categories.delete(id);
    }
  }
}
