import 'package:intl/intl.dart';
import 'package:life_game/core/constants/economy_config.dart';
import 'package:life_game/core/domain/business_rules.dart';

abstract final class BusinessFormatters {
  static final NumberFormat _wholeNumber = NumberFormat('#,##0', 'en_US');
  static final NumberFormat _moneyNumber = NumberFormat('#,##0.##', 'en_US');
  static final NumberFormat _editableMoneyNumber = NumberFormat(
    '0.##',
    'en_US',
  );

  static String money(int cents) {
    final amount = cents / 100;
    return '\$${_moneyNumber.format(amount)}';
  }

  /// Formats integer cents for a numeric text field without currency symbol
  /// or grouping separators (e.g., `1000` or `1250.5`).
  static String editableMoney(int cents) =>
      _editableMoneyNumber.format(cents / 100);

  static String count(int value) => _wholeNumber.format(value);

  /// Parses a user-entered dollar amount into integer cents.
  /// Accepts commas and at most two decimal places; negatives are rejected.
  static int? parseCents(String raw) {
    // Accept either plain digits (1000000.50) or correctly grouped dollars
    // (1,000,000.50). A currency symbol is allowed only as a leading prefix.
    final input = raw.trim();
    final validFormat = RegExp(
      r'^\$?\s*(?:\d{1,7}|\d{1,3}(?:,\d{3}){1,2})(?:\.\d{1,2})?$',
    );
    if (!validFormat.hasMatch(input)) return null;

    final normalized = input
        .replaceFirst(RegExp(r'^\$\s*'), '')
        .replaceAll(',', '');
    final parts = normalized.split('.');
    final dollars = int.tryParse(parts[0]);
    if (dollars == null || dollars > EconomyConfig.maxMoneyCents ~/ 100) {
      return null;
    }
    final fractional = parts.length == 1
        ? 0
        : int.parse(parts[1].padRight(2, '0'));
    final cents = dollars * 100 + fractional;
    return cents <= EconomyConfig.maxMoneyCents ? cents : null;
  }

  static String errorMessage(BusinessRuleException error) =>
      switch (error.failure) {
        BusinessRuleFailure.projectNameRequired => 'Enter a project name.',
        BusinessRuleFailure.invalidInitialBudget =>
          'Enter a valid initial budget (up to \$9,999,999.99).',
        BusinessRuleFailure.budgetBelowTransactions =>
          'Initial budget is too low for existing recorded expenses.',
        BusinessRuleFailure.invalidAmount =>
          'Enter an amount greater than zero (up to \$9,999,999.99).',
        BusinessRuleFailure.invalidCustomerAmount =>
          'A new customer does not have a money amount.',
        BusinessRuleFailure.insufficientBudget =>
          'This transaction exceeds the available project budget.',
        BusinessRuleFailure.projectNotFound =>
          'This project is no longer available. Refresh and try again.',
      };
}
