/// A savings goal (table: savings_goals).
/// Contributions are stored separately in savings_contributions.
class SavingsGoalModel {
  final int? id;
  final String title;
  final double targetAmount;
  final double currentAmount;
  final DateTime targetDate;
  final DateTime createdAt;

  const SavingsGoalModel({
    this.id,
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
    required this.targetDate,
    required this.createdAt,
  });

  /// 0.0 – 1.0 (clamped).
  double get progress =>
      targetAmount <= 0 ? 0 : (currentAmount / targetAmount).clamp(0.0, 1.0);

  double get remaining =>
      (targetAmount - currentAmount).clamp(0, double.infinity);

  bool get isComplete => currentAmount >= targetAmount;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'target_amount': targetAmount,
        'current_amount': currentAmount,
        'target_date': targetDate.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
      };

  factory SavingsGoalModel.fromMap(Map<String, Object?> map) {
    return SavingsGoalModel(
      id: map['id'] as int?,
      title: map['title'] as String,
      targetAmount: (map['target_amount'] as num).toDouble(),
      currentAmount: (map['current_amount'] as num).toDouble(),
      targetDate: DateTime.parse(map['target_date'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  SavingsGoalModel copyWith({
    int? id,
    String? title,
    double? targetAmount,
    double? currentAmount,
    DateTime? targetDate,
  }) {
    return SavingsGoalModel(
      id: id ?? this.id,
      title: title ?? this.title,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      targetDate: targetDate ?? this.targetDate,
      createdAt: createdAt,
    );
  }
}
