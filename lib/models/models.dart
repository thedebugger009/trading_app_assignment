import '../core/money.dart';

/// A single market snapshot. All prices are integer paise.
class Quote {
  const Quote({
    required this.symbol,
    required this.open,
    required this.last,
    required this.previous,
  });

  final String symbol;
  final int open, last, previous;

  /// Change versus the session open, in paise.
  int get change => last - open;

  /// Change versus the session open, in basis points (rounded).
  int get changePercent => open == 0 ? 0 : divRound(change * 10000, open);

  /// 1 = last tick moved up, -1 = down, 0 = unchanged.
  int get direction => last.compareTo(previous);
}

class Watchlist {
  Watchlist({required this.id, required this.name, required this.symbols});
  final String id;
  String name;
  final List<String> symbols;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'symbols': symbols};

  factory Watchlist.fromJson(Map<dynamic, dynamic> json) => Watchlist(
        id: json['id'] as String,
        name: json['name'] as String,
        symbols: List<String>.from(json['symbols'] as List),
      );
}

/// A position. [invested] is the exact total cost in paise, so the average
/// price is derived and never accumulates rounding error.
class Holding {
  Holding({required this.symbol, required this.quantity, required this.invested});

  final String symbol;
  int quantity;
  int invested;

  int get averagePrice => quantity == 0 ? 0 : divRound(invested, quantity);
  int currentValue(int ltp) => quantity * ltp;
  int pnl(int ltp) => currentValue(ltp) - invested;
  int pnlBasisPoints(int ltp) =>
      invested == 0 ? 0 : divRound(pnl(ltp) * 10000, invested);

  void applyBuy(int qty, int cost) {
    quantity += qty;
    invested += cost;
  }

  /// Sells [qty] shares and removes the proportional share of the cost basis.
  void applySell(int qty) {
    final removed = qty == quantity ? invested : divRound(invested * qty, quantity);
    invested -= removed;
    quantity -= qty;
  }

  Map<String, dynamic> toJson() =>
      {'symbol': symbol, 'quantity': quantity, 'invested': invested};

  factory Holding.fromJson(Map<dynamic, dynamic> json) {
    final quantity = json['quantity'] as int;
    // Older saves stored `averagePrice`; keep them readable.
    final invested = json['invested'] as int? ??
        (json['averagePrice'] as int) * quantity;
    return Holding(
      symbol: json['symbol'] as String,
      quantity: quantity,
      invested: invested,
    );
  }
}

class Order {
  Order({
    required this.symbol,
    required this.quantity,
    required this.price,
    required this.isBuy,
    required this.time,
  });

  final String symbol;
  final int quantity, price;
  final bool isBuy;
  final DateTime time;

  int get value => quantity * price;

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'price': price,
        'isBuy': isBuy,
        'time': time.toIso8601String(),
      };

  factory Order.fromJson(Map<dynamic, dynamic> json) => Order(
        symbol: json['symbol'] as String,
        quantity: json['quantity'] as int,
        price: json['price'] as int,
        isBuy: json['isBuy'] as bool,
        time: DateTime.parse(json['time'] as String),
      );
}

/// Outcome of trying to place an order: either [order] or [error] is set.
class OrderResult {
  const OrderResult.success(Order this.order) : error = null;
  const OrderResult.failure(String this.error) : order = null;
  final Order? order;
  final String? error;
}

enum HoldingSort { pnl, symbol, value }
