import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/app_theme.dart';
import 'package:trading_app/models/models.dart';
import 'package:trading_app/services/order_validator.dart';

void main() {
  group('money formatting', () {
    test('formats paise without floating point artifacts', () {
      expect(money(12345), '₹123.45');
      expect(money(-250, signed: true), '-₹2.50');
      expect(money(5), '₹0.05');
    });

    test('uses Indian digit grouping', () {
      expect(money(12345678), '₹1,23,456.78');
      expect(money(10000000), '₹1,00,000.00');
    });

    test('divRound rounds half away from zero', () {
      expect(divRound(5, 2), 3);
      expect(divRound(-5, 2), -3);
      expect(divRound(1, 3), 0);
      expect(divRound(2, 3), 1);
    });
  });

  group('holding cost basis', () {
    test('keeps every paisa when averaging in', () {
      final h = Holding(symbol: 'ITC', quantity: 1, invested: 10001);
      h.applyBuy(2, 20000);
      expect(h.quantity, 3);
      expect(h.invested, 30001); // exact, no truncation drift
    });

    test('partial sell removes a proportional cost, full sell zeroes it', () {
      final h = Holding(symbol: 'ITC', quantity: 3, invested: 30001);
      h.applySell(1);
      expect(h.quantity, 2);
      expect(h.invested, 20001);
      h.applySell(2);
      expect(h.quantity, 0);
      expect(h.invested, 0);
    });

    test('pnl is exact', () {
      final h = Holding(symbol: 'LT', quantity: 10, invested: 3642800);
      expect(h.pnl(364290), 100);
    });
  });

  group('order validation', () {
    OrderCheck buy(String q, {int balance = 1000000}) => OrderValidator.check(
        input: q, isBuy: true, price: 100000, balance: balance, held: 0);
    OrderCheck sell(String q, {int held = 5}) => OrderValidator.check(
        input: q, isBuy: false, price: 100000, balance: 0, held: held);

    test('rejects empty, zero, negative and fractional quantities', () {
      expect(buy('').isValid, isFalse);
      expect(buy('0').error, contains('greater than zero'));
      expect(buy('-3').error, contains('negative'));
      expect(buy('1.5').error, contains('whole'));
      expect(buy('abc').isValid, isFalse);
    });

    test('blocks a buy above the balance', () {
      expect(buy('10').isValid, isTrue); // 10 x 1000 = 10,000 == balance
      final over = buy('11');
      expect(over.isValid, isFalse);
      expect(over.quantity, 11); // still available for the projected value
    });

    test('blocks a sell above the held quantity', () {
      expect(sell('5').isValid, isTrue);
      expect(sell('6').error, contains('only hold 5'));
      expect(sell('1', held: 0).error, contains('do not hold'));
    });
  });
}
