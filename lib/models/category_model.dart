import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:pocketflow/core/constants/app_icons.dart';

/// A transaction category with icon and color.
class CategoryModel extends Equatable {
  final String id;
  final String name;

  /// Key into [AppIcons.all]; persisted instead of a raw code point so
  /// release builds keep working with icon-font tree shaking.
  final String iconKey;
  final int colorValue;
  final bool isIncome;
  final bool isCustom;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.isIncome,
    this.isCustom = false,
  });

  IconData get icon => AppIcons.resolve(iconKey);
  Color get color => Color(colorValue);

  CategoryModel copyWith({String? name, String? iconKey, int? colorValue}) {
    return CategoryModel(
      id: id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      isIncome: isIncome,
      isCustom: isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'isIncome': isIncome,
        'isCustom': isCustom,
      };

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Category',
      iconKey: json['iconKey'] as String? ?? 'other',
      colorValue: json['colorValue'] as int? ?? 0xFF95A5A6,
      isIncome: json['isIncome'] as bool? ?? false,
      isCustom: json['isCustom'] as bool? ?? true,
    );
  }

  @override
  List<Object?> get props => [id, name, iconKey, colorValue, isIncome, isCustom];
}

/// Built-in categories seeded on first launch.
class DefaultCategories {
  DefaultCategories._();

  static const List<CategoryModel> all = [
    // Expense
    CategoryModel(id: 'food', name: 'Food', iconKey: 'food', colorValue: 0xFFFF6B6B, isIncome: false),
    CategoryModel(id: 'shopping', name: 'Shopping', iconKey: 'shopping', colorValue: 0xFF4ECDC4, isIncome: false),
    CategoryModel(id: 'transport', name: 'Transport', iconKey: 'transport', colorValue: 0xFF45B7D1, isIncome: false),
    CategoryModel(id: 'bills', name: 'Bills', iconKey: 'bills', colorValue: 0xFF7C9885, isIncome: false),
    CategoryModel(id: 'health', name: 'Health', iconKey: 'health', colorValue: 0xFFE84393, isIncome: false),
    CategoryModel(id: 'education', name: 'Education', iconKey: 'education', colorValue: 0xFFA0836A, isIncome: false),
    CategoryModel(id: 'entertainment', name: 'Entertainment', iconKey: 'entertainment', colorValue: 0xFF9B59B6, isIncome: false),
    CategoryModel(id: 'travel', name: 'Travel', iconKey: 'travel', colorValue: 0xFFE67E22, isIncome: false),
    CategoryModel(id: 'other', name: 'Other', iconKey: 'other', colorValue: 0xFF95A5A6, isIncome: false),
    // Income
    CategoryModel(id: 'salary', name: 'Salary', iconKey: 'salary', colorValue: 0xFF2ECC71, isIncome: true),
    CategoryModel(id: 'investment', name: 'Investment', iconKey: 'investment', colorValue: 0xFF3498DB, isIncome: true),
    CategoryModel(id: 'gift', name: 'Gift', iconKey: 'gift', colorValue: 0xFFE91E63, isIncome: true),
    CategoryModel(id: 'other_income', name: 'Other', iconKey: 'other', colorValue: 0xFF16A085, isIncome: true),
  ];

  /// Palette offered when creating custom categories.
  static const List<int> palette = [
    0xFFFF6B6B, 0xFF4ECDC4, 0xFF45B7D1, 0xFF7C9885, 0xFFE84393,
    0xFFA0836A, 0xFF9B59B6, 0xFFE67E22, 0xFF2ECC71, 0xFF3498DB,
    0xFFE91E63, 0xFF16A085, 0xFFF39C12, 0xFF2563EB, 0xFF64748B,
  ];
}

/// Hand-written Hive adapter for [CategoryModel].
class CategoryModelAdapter extends TypeAdapter<CategoryModel> {
  @override
  final int typeId = 1;

  @override
  CategoryModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CategoryModel(
      id: fields[0] as String,
      name: fields[1] as String,
      iconKey: fields[2] as String,
      colorValue: fields[3] as int,
      isIncome: fields[4] as bool,
      isCustom: fields[5] as bool,
    );
  }

  @override
  void write(BinaryWriter writer, CategoryModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.iconKey)
      ..writeByte(3)
      ..write(obj.colorValue)
      ..writeByte(4)
      ..write(obj.isIncome)
      ..writeByte(5)
      ..write(obj.isCustom);
  }
}
