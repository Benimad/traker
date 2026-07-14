import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:pocketflow/core/constants/app_icons.dart';

/// A savings goal with a target amount and optional deadline.
class GoalModel extends Equatable {
  final String id;
  final String name;
  final double targetAmount;
  final double savedAmount;
  final DateTime? deadline;
  final String iconKey;
  final int colorValue;
  final DateTime createdAt;

  const GoalModel({
    required this.id,
    required this.name,
    required this.targetAmount,
    this.savedAmount = 0,
    this.deadline,
    this.iconKey = 'goal_star',
    this.colorValue = 0xFF2563EB,
    required this.createdAt,
  });

  IconData get icon => AppIcons.resolve(iconKey);
  Color get color => Color(colorValue);

  /// 0.0 – 1.0 completion ratio.
  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);

  bool get isCompleted => savedAmount >= targetAmount && targetAmount > 0;

  double get remainingAmount =>
      (targetAmount - savedAmount).clamp(0.0, double.infinity);

  GoalModel copyWith({
    String? name,
    double? targetAmount,
    double? savedAmount,
    DateTime? deadline,
    bool clearDeadline = false,
    String? iconKey,
    int? colorValue,
  }) {
    return GoalModel(
      id: id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      savedAmount: savedAmount ?? this.savedAmount,
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'targetAmount': targetAmount,
        'savedAmount': savedAmount,
        'deadline': deadline?.toIso8601String(),
        'iconKey': iconKey,
        'colorValue': colorValue,
        'createdAt': createdAt.toIso8601String(),
      };

  factory GoalModel.fromJson(Map<String, dynamic> json) {
    return GoalModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Goal',
      targetAmount: (json['targetAmount'] as num).toDouble(),
      savedAmount: (json['savedAmount'] as num? ?? 0).toDouble(),
      deadline: json['deadline'] == null
          ? null
          : DateTime.tryParse(json['deadline'] as String),
      iconKey: json['iconKey'] as String? ?? 'goal_star',
      colorValue: json['colorValue'] as int? ?? 0xFF2563EB,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props =>
      [id, name, targetAmount, savedAmount, deadline, iconKey, colorValue];
}

/// Hand-written Hive adapter for [GoalModel].
class GoalModelAdapter extends TypeAdapter<GoalModel> {
  @override
  final int typeId = 3;

  @override
  GoalModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return GoalModel(
      id: fields[0] as String,
      name: fields[1] as String,
      targetAmount: fields[2] as double,
      savedAmount: fields[3] as double,
      deadline: fields[4] as DateTime?,
      iconKey: fields[5] as String,
      colorValue: fields[6] as int,
      createdAt: fields[7] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, GoalModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.targetAmount)
      ..writeByte(3)
      ..write(obj.savedAmount)
      ..writeByte(4)
      ..write(obj.deadline)
      ..writeByte(5)
      ..write(obj.iconKey)
      ..writeByte(6)
      ..write(obj.colorValue)
      ..writeByte(7)
      ..write(obj.createdAt);
  }
}
