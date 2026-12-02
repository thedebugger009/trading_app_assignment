import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/app_controller.dart';
import '../../core/app_theme.dart';
import '../market/market_view.dart';
import '../orders/orders_view.dart';
import '../portfolio/holdings_view.dart';
import '../watchlist/watchlists_view.dart';

/// App shell: brand bar, the three main tabs and the bottom navigation.
class TradingHome extends GetView<AppController> {
  const TradingHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final pageIndex = controller.selectedTab.value;
      final pages = <Widget>[
        WatchlistsView(app: controller),
        MarketView(app: controller),
        HoldingsView(app: controller),
      ];

      return Scaffold(
        appBar: AppBar(
          titleSpacing: 16,
          title: const _BrandMark(),
          actions: [
            IconButton(
              tooltip: controller.isDarkMode.value
                  ? 'Switch to light mode'
                  : 'Switch to dark mode',
              icon: Icon(
                controller.isDarkMode.value
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
              ),
              onPressed: controller.toggleTheme,
            ),
            IconButton(
              tooltip: 'Order history',
              icon: const Icon(Icons.receipt_long_rounded),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => OrdersView(app: controller)),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: SafeArea(top: false, child: pages[pageIndex]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: pageIndex,
          onDestinationSelected: (value) => controller.selectedTab.value = value,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.bookmark_border_rounded),
              selectedIcon: Icon(Icons.bookmark_rounded),
              label: 'Watchlists',
            ),
            NavigationDestination(
              icon: Icon(Icons.candlestick_chart_outlined),
              selectedIcon: Icon(Icons.candlestick_chart_rounded),
              label: 'Market',
            ),
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Holdings',
            ),
          ],
        ),
      );
    });
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: Image.asset(
            'assets/app_logo/app_logo.png',
            width: 32,
            height: 32,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                Icon(Icons.show_chart_rounded, color: AppColors.gold),
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'MERIDIAN',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 3,
          ),
        ),
      ]);
}
