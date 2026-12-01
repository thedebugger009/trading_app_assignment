import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/models.dart';

/// Wallet, watchlists, holdings and order history, persisted in Hive.
class PortfolioStore extends ChangeNotifier {
  PortfolioStore._(this._box);
  final Box<String> _box;

  static const startingBalance = 10000000; // INR 1,00,000.00 in paise

  int balance = startingBalance;
  final List<Watchlist> watchlists = [];
  final Map<String, Holding> holdings = {};
  final List<Order> orders = [];

  static Future<PortfolioStore> open() async {
    await Hive.initFlutter();
    final store = PortfolioStore._(await Hive.openBox<String>('meridian_trade'));
    store._restore();
    return store;
  }

  void _seedDefaults() {
    watchlists.add(Watchlist(
      id: 'core',
      name: 'Core Watchlist',
      symbols: ['RELIANCE', 'TCS', 'INFY'],
    ));
  }

  void _restore() {
    final raw = _box.get('state');
    if (raw == null) {
      _seedDefaults();
      return;
    }
    try {
      final state = jsonDecode(raw) as Map<String, dynamic>;
      final restoredBalance = state['balance'] as int;
      final restoredLists = (state['watchlists'] as List)
          .map((e) => Watchlist.fromJson(e as Map<String, dynamic>))
          .toList();
      final restoredHoldings = (state['holdings'] as List)
          .map((e) => Holding.fromJson(e as Map<String, dynamic>));
      final restoredOrders = (state['orders'] as List)
          .map((e) => Order.fromJson(e as Map<String, dynamic>))
          .toList();

      balance = restoredBalance;
      watchlists.addAll(restoredLists);
      for (final holding in restoredHoldings) {
        holdings[holding.symbol] = holding;
      }
      orders.addAll(restoredOrders);
      if (watchlists.isEmpty) _seedDefaults();
    } catch (error) {
      // A corrupted save must never brick the app: start clean instead.
      debugPrint('Could not restore saved state, starting fresh: $error');
      balance = startingBalance;
      watchlists.clear();
      holdings.clear();
      orders.clear();
      _seedDefaults();
    }
  }

  Future<void> _save() async {
    try {
      await _box.put(
        'state',
        jsonEncode({
          'balance': balance,
          'watchlists': watchlists.map((e) => e.toJson()).toList(),
          'holdings': holdings.values.map((e) => e.toJson()).toList(),
          'orders': orders.map((e) => e.toJson()).toList(),
        }),
      );
    } catch (error) {
      debugPrint('Could not persist state: $error');
    }
  }

  /// Call after mutating anything: notifies the UI first, then persists.
  Future<void> changed() async {
    notifyListeners();
    await _save();
  }

  Future<void> reset() async {
    balance = startingBalance;
    watchlists.clear();
    _seedDefaults();
    holdings.clear();
    orders.clear();
    await changed();
  }

  /// Executes a simulated market order at [price] (paise per share).
  Future<OrderResult> execute({
    required String symbol,
    required int quantity,
    required int price,
    required bool isBuy,
  }) async {
    if (quantity <= 0) {
      return const OrderResult.failure('Quantity must be greater than zero.');
    }
    final value = quantity * price;
    final holding = holdings[symbol];

    if (isBuy) {
      if (value > balance) {
        return const OrderResult.failure('Insufficient available balance.');
      }
      balance -= value;
      if (holding == null) {
        holdings[symbol] =
            Holding(symbol: symbol, quantity: quantity, invested: value);
      } else {
        holding.applyBuy(quantity, value);
      }
    } else {
      if (holding == null || quantity > holding.quantity) {
        return const OrderResult.failure(
          'You do not hold enough shares to sell this quantity.',
        );
      }
      balance += value;
      holding.applySell(quantity);
      if (holding.quantity == 0) holdings.remove(symbol);
    }

    final order = Order(
      symbol: symbol,
      quantity: quantity,
      price: price,
      isBuy: isBuy,
      time: DateTime.now(),
    );
    orders.insert(0, order);
    await changed();
    return OrderResult.success(order);
  }
}
