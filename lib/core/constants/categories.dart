import 'package:flutter/material.dart';

/// A transaction category with its icon and accent colour.
class CategoryInfo {
  final String name;
  final IconData icon;
  final Color color;
  const CategoryInfo(this.name, this.icon, this.color);
}

const List<CategoryInfo> expenseCategories = [
  CategoryInfo('Food', Icons.restaurant_rounded, Color(0xFFF97316)),
  CategoryInfo('Transport', Icons.directions_car_rounded, Color(0xFF3B82F6)),
  CategoryInfo('Shopping', Icons.shopping_bag_rounded, Color(0xFFA855F7)),
  CategoryInfo('Education', Icons.school_rounded, Color(0xFF14B8A6)),
  CategoryInfo('Health', Icons.favorite_rounded, Color(0xFF22C55E)),
  CategoryInfo('Entertainment', Icons.movie_rounded, Color(0xFFEC4899)),
  CategoryInfo('Bills', Icons.receipt_long_rounded, Color(0xFFF59E0B)),
  CategoryInfo('Rent', Icons.home_rounded, Color(0xFF6366F1)),
  CategoryInfo('Other', Icons.category_rounded, Color(0xFF94A3B8)),
];

const List<CategoryInfo> incomeCategories = [
  CategoryInfo('Salary', Icons.work_rounded, Color(0xFF22C55E)),
  CategoryInfo('Freelance', Icons.laptop_mac_rounded, Color(0xFF3B82F6)),
  CategoryInfo('Business', Icons.storefront_rounded, Color(0xFFA855F7)),
  CategoryInfo('Scholarship', Icons.school_rounded, Color(0xFF14B8A6)),
  CategoryInfo('Gift', Icons.card_giftcard_rounded, Color(0xFFEC4899)),
  CategoryInfo('Other', Icons.category_rounded, Color(0xFF94A3B8)),
];

/// Look up icon/colour for a stored category name.
CategoryInfo categoryInfo(String name, {required bool isIncome}) {
  final list = isIncome ? incomeCategories : expenseCategories;
  for (final c in list) {
    if (c.name == name) return c;
  }
  // Fall back to the other list, then to "Other".
  final other = isIncome ? expenseCategories : incomeCategories;
  for (final c in other) {
    if (c.name == name) return c;
  }
  return list.last;
}

/// Payment methods — includes Pakistani mobile wallets.
const List<String> paymentMethods = [
  'Cash',
  'Bank',
  'Debit Card',
  'Credit Card',
  'JazzCash',
  'Easypaisa',
];

IconData paymentMethodIcon(String method) {
  switch (method) {
    case 'Cash':
      return Icons.payments_rounded;
    case 'Bank':
      return Icons.account_balance_rounded;
    case 'Debit Card':
    case 'Credit Card':
      return Icons.credit_card_rounded;
    case 'JazzCash':
    case 'Easypaisa':
      return Icons.phone_android_rounded;
    default:
      return Icons.account_balance_wallet_rounded;
  }
}
