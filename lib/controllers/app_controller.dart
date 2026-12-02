import 'package:get/get.dart';
import '../models/models.dart';
import '../services/market_feed.dart';
import '../services/portfolio_store.dart';

/// Owns the long-lived services and every user action. Views never calculate
/// balances or mutate models directly.
class AppController extends GetxController {
  AppController({required this.store});
  final PortfolioStore store;
  final MarketFeed market = MarketFeed();

  // UI state that must survive switching tabs.
  final selectedTab = 0.obs;
  final selectedWatchlist = 0.obs;
  final holdingSort = HoldingSort.pnl.obs;
  final isDarkMode = false.obs;

  void toggleTheme() => isDarkMode.toggle();

  /// Latest traded price for [symbol], in paise.
  int ltp(String symbol) => market.quotes[symbol]!.value.last;

  // ---------------------------------------------------------------- orders

  /// Executes at the LTP read *right now*, i.e. at the moment of submission.
  Future<OrderResult> placeOrder({
    required String symbol,
    required int quantity,
    required bool isBuy,
  }) =>
      store.execute(
        symbol: symbol,
        quantity: quantity,
        price: ltp(symbol),
        isBuy: isBuy,
      );

  // ------------------------------------------------------------ watchlists

  String? _validateName(String name, {Watchlist? except}) {
    if (name.isEmpty) return 'Name cannot be empty.';
    if (name.length > 24) return 'Keep the name under 24 characters.';
    final clash = store.watchlists.any(
      (w) => w != except && w.name.toLowerCase() == name.toLowerCase(),
    );
    return clash ? 'A watchlist with this name already exists.' : null;
  }

  /// Returns an error message, or null on success.
  Future<String?> createWatchlist(String rawName) async {
    final name = rawName.trim();
    final error = _validateName(name);
    if (error != null) return error;
    store.watchlists.add(Watchlist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      symbols: [],
    ));
    selectedWatchlist.value = store.watchlists.length - 1;
    await store.changed();
    return null;
  }

  Future<String?> renameWatchlist(Watchlist watchlist, String rawName) async {
    final name = rawName.trim();
    final error = _validateName(name, except: watchlist);
    if (error != null) return error;
    watchlist.name = name;
    await store.changed();
    return null;
  }

  Future<String?> deleteWatchlist(Watchlist watchlist) async {
    if (store.watchlists.length <= 1) return 'Keep at least one watchlist.';
    store.watchlists.remove(watchlist);
    selectedWatchlist.value = 0;
    await store.changed();
    return null;
  }

  Future<void> toggleSymbol(Watchlist watchlist, String symbol) async {
    if (!watchlist.symbols.remove(symbol)) watchlist.symbols.add(symbol);
    await store.changed();
  }

  Future<void> removeSymbol(Watchlist watchlist, String symbol) async {
    watchlist.symbols.remove(symbol);
    await store.changed();
  }

  Future<void> insertSymbol(Watchlist watchlist, int index, String symbol) async {
    if (watchlist.symbols.contains(symbol)) return;
    final at = index > watchlist.symbols.length ? watchlist.symbols.length : index;
    watchlist.symbols.insert(at, symbol);
    await store.changed();
  }

  Future<void> reorder(Watchlist watchlist, int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    final symbol = watchlist.symbols.removeAt(oldIndex);
    watchlist.symbols.insert(newIndex, symbol);
    await store.changed();
  }

  @override
  void onClose() {
    market.dispose();
    super.onClose();
  }
}
