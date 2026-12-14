/// A monthly budget (table: budgets).
/// category == 'Overall' means the whole-month budget; otherwise it is a
/// category budget that only counts matching expense transactions.
class BudgetModel {
  final int? id;
  final String category;
  final double limit;
  final int month;
  final int year;
  final DateTime createdAt;

  const BudgetModel({
    this.id,
    required this.category,
    required this.limit,
    required this.month,
    required this.year,
    required this.createdAt,
  });

  bool get isOverall => category == 'Overall';

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'category': category,
        'budget_limit': limit,
        'month': month,
        'year': year,
        'created_at': createdAt.toIso8601String(),
      };

  factory BudgetModel.fromMap(Map<String, Object?> map) {
    return BudgetModel(
      id: map['id'] as int?,
      category: map['category'] as String,
      limit: (map['budget_limit'] as num).toDouble(),
      month: map['month'] as int,
      year: map['year'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  BudgetModel copyWith({int? id, String? category, double? limit}) {
    return BudgetModel(
      id: id ?? this.id,
      category: category ?? this.category,
      limit: limit ?? this.limit,
      month: month,
      year: year,
      createdAt: createdAt,
    );
  }
}
