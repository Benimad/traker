import 'package:equatable/equatable.dart';
import 'package:hive/hive.dart';

/// The window a budget applies to.
enum BudgetPeriod { daily, weekly, monthly }

extension BudgetPeriodLabel on BudgetPeriod {
  String get label => switch (this) {
        BudgetPeriod.daily => 'Daily',
        BudgetPeriod.weekly => 'Weekly',
        BudgetPeriod.monthly => 'Monthly',
      };
}

/// A spending limit, either overall (categoryId == null) or per category.
class BudgetModel extends Equatable {
  final String id;

  /// Null means the budget covers all expense categories.
  final String? categoryId;
  final double amount;
  final BudgetPeriod period;
  final DateTime createdAt;

  const BudgetModel({
    required this.id,
    this.categoryId,
    required this.amount,
    required this.period,
    required this.createdAt,
  });

  BudgetModel copyWith({double? amount, BudgetPeriod? period}) {
    return BudgetModel(
      id: id,
      categoryId: categoryId,
      amount: amount ?? this.amount,
      period: period ?? this.period,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'categoryId': categoryId,
        'amount': amount,
        'period': period.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    return BudgetModel(
      id: json['id'] as String,
      categoryId: json['categoryId'] as String?,
      amount: (json['amount'] as num).toDouble(),
      period: BudgetPeriod.values.firstWhere(
        (p) => p.name == json['period'],
        orElse: () => BudgetPeriod.monthly,
      ),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [id, categoryId, amount, period];
}

/// Hand-written Hive adapter for [BudgetModel].
class BudgetModelAdapter extends TypeAdapter<BudgetModel> {
  @override
  final int typeId = 2;

  @override
  BudgetModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BudgetModel(
      id: fields[0] as String,
      categoryId: fields[1] as String?,
      amount: fields[2] as double,
      period: BudgetPeriod.values[fields[3] as int],
      createdAt: fields[4] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, BudgetModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.categoryId)
      ..writeByte(2)
      ..write(obj.amount)
      ..writeByte(3)
      ..write(obj.period.index)
      ..writeByte(4)
      ..write(obj.createdAt);
  }
}
