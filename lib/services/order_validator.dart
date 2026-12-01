import '../core/money.dart';

/// Result of validating an order ticket. [quantity] is set whenever the text
/// parsed to a usable whole number, even if a balance/holding check failed, so
/// the UI can still show a projected order value.
class OrderCheck {
  const OrderCheck({this.quantity, this.error});
  final int? quantity;
  final String? error;
  bool get isValid => error == null && quantity != null;
}

abstract final class OrderValidator {
  static const maxQuantity = 100000;

  static OrderCheck check({
    required String input,
    required bool isBuy,
    required int price,
    required int balance,
    required int held,
  }) {
    final text = input.trim();
    if (text.isEmpty) return const OrderCheck(error: 'Enter a quantity.');
    if (text.contains('-')) {
      return const OrderCheck(error: 'Quantity cannot be negative.');
    }
    if (text.contains('.') || text.contains(',')) {
      return const OrderCheck(error: 'Only whole shares are allowed, no decimals.');
    }
    final quantity = int.tryParse(text);
    if (quantity == null) {
      return const OrderCheck(error: 'Enter a valid whole number.');
    }
    if (quantity == 0) {
      return const OrderCheck(error: 'Quantity must be greater than zero.');
    }
    if (quantity > maxQuantity) {
      return OrderCheck(
        error: 'Maximum ${groupIndian(maxQuantity)} shares per order.',
      );
    }

    if (isBuy) {
      final value = quantity * price;
      if (value > balance) {
        return OrderCheck(
          quantity: quantity,
          error: 'Order value ${money(value)} exceeds your balance of ${money(balance)}.',
        );
      }
    } else if (quantity > held) {
      return OrderCheck(
        quantity: quantity,
        error: held == 0
            ? 'You do not hold any shares of this stock.'
            : 'You only hold $held share${held == 1 ? '' : 's'}.',
      );
    }
    return OrderCheck(quantity: quantity);
  }
}
