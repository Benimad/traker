import 'package:pocketflow/models/transaction_model.dart';
import 'package:pocketflow/services/hive_service.dart';

/// CRUD access to the transactions box.
class TransactionRepository {
  const TransactionRepository();

  List<TransactionModel> getAll() {
    final list = HiveService.transactions.values.toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  Future<void> upsert(TransactionModel transaction) =>
      HiveService.transactions.put(transaction.id, transaction);

  Future<void> delete(String id) => HiveService.transactions.delete(id);
}
