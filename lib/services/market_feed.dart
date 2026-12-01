import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/models.dart';

/// The only price source used by all screens. Prices are integer paise, so no
/// floating point rounding ever reaches a calculation.
///
/// Every symbol owns a [ValueNotifier], so a tick rebuilds only the widgets
/// bound to that symbol. Ticks are produced on a fixed 50 ms cadence; the rate
/// is [ticksPerSecond] (overall, across all symbols) and can be changed at
/// runtime, e.g. from the stress-test switch on the Market screen.
class MarketFeed {
  MarketFeed({int initialTicksPerSecond = normalTps})
      : ticksPerSecond = ValueNotifier(initialTicksPerSecond) {
    for (final entry in _opening.entries) {
      quotes[entry.key] = ValueNotifier(Quote(
        symbol: entry.key,
        open: entry.value,
        last: entry.value,
        previous: entry.value,
      ));
      history[entry.key] = [entry.value];
    }
    _timer = Timer.periodic(_pumpInterval, (_) => _pump());
  }

  /// ~1.2 ticks per stock per second.
  static const normalTps = 12;

  /// 8 ticks per stock per second (80 overall) for stress testing.
  static const stressTps = 80;

  static const historyLength = 48;
  static const _pumpInterval = Duration(milliseconds: 50);

  static const symbols = [
    'RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK',
    'SBIN', 'ITC', 'LT', 'BHARTIARTL', 'AXISBANK',
  ];
  static const _opening = {
    'RELIANCE': 286450,
    'TCS': 412870,
    'INFY': 182640,
    'HDFCBANK': 171560,
    'ICICIBANK': 128975,
    'SBIN': 77240,
    'ITC': 43210,
    'LT': 364280,
    'BHARTIARTL': 163520,
    'AXISBANK': 109840,
  };

  final Random _random = Random();
  final Map<String, ValueNotifier<Quote>> quotes = {};

  /// Recent last-prices per symbol, used for sparklines.
  final Map<String, List<int>> history = {};

  /// Overall ticks per second. Change it to speed up or slow down the feed.
  final ValueNotifier<int> ticksPerSecond;

  /// Bumped at most once per pump (<= 20 times a second), never per tick.
  /// Used where something depends on *all* prices, e.g. holdings sort order.
  final ValueNotifier<int> revision = ValueNotifier(0);

  late final Timer _timer;
  double _carry = 0;

  void _pump() {
    _carry += ticksPerSecond.value * _pumpInterval.inMilliseconds / 1000;
    final count = _carry.floor();
    if (count == 0) return;
    _carry -= count;
    for (var i = 0; i < count; i++) {
      _tick();
    }
    revision.value++;
  }

  void _tick() {
    final symbol = symbols[_random.nextInt(symbols.length)];
    final notifier = quotes[symbol]!;
    final old = notifier.value;

    // Random walk of +/-0.12% with a gentle pull back towards the open so
    // prices stay believable over long sessions.
    final bps = _random.nextInt(25) - 12;
    var delta = old.last * bps ~/ 10000;
    delta += (old.open - old.last) ~/ 500;
    if (delta == 0) delta = _random.nextBool() ? 1 : -1;

    final last = max(100, old.last + delta);
    notifier.value = Quote(
      symbol: symbol,
      open: old.open,
      previous: old.last,
      last: last,
    );

    final prices = history[symbol]!..add(last);
    if (prices.length > historyLength) prices.removeAt(0);
  }

  void dispose() {
    _timer.cancel();
    for (final quote in quotes.values) {
      quote.dispose();
    }
    ticksPerSecond.dispose();
    revision.dispose();
  }
}
