import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/utilities/formatters.dart';
import 'package:spendwise/models/transaction_model.dart';

void main() {
  test('PKR money formatting (Pakistan default)', () {
    expect(money(45000, 'PKR'), 'PKR 45,000');
    expect(money(1250.5, 'PKR'), 'PKR 1,250.50');
    expect(money(-500, 'PKR'), '-PKR 500');
    expect(money(99, 'USD'), '\$99');
    expect(compactNumber(45000), '45k');
  });

  test('Transaction model map round-trip', () {
    final now = DateTime(2026, 12, 14, 13, 0);
    final t = TransactionModel(
      id: 1,
      title: 'Chicken Biryani',
      amount: 450,
      type: 'expense',
      category: 'Food',
      paymentMethod: 'Cash',
      description: 'Lunch',
      date: now,
      createdAt: now,
      updatedAt: now,
    );
    final restored = TransactionModel.fromMap(t.toMap());
    expect(restored.title, 'Chicken Biryani');
    expect(restored.amount, 450);
    expect(restored.isIncome, isFalse);
    expect(restored.date, now);
  });
}
