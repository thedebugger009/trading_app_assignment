import 'package:flutter/material.dart';

import '../../controllers/app_controller.dart';
import '../../core/app_theme.dart';
import '../../services/market_feed.dart';
import '../../widgets/trade_widgets.dart';
import 'ticket_view.dart';

void openTicket(BuildContext context, AppController app, String symbol) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => TicketView(symbol: symbol, app: app),
    ),
  );
}

/// Live overview of all 10 stocks plus the wallet and feed-speed switch.
class MarketView extends StatelessWidget {
  const MarketView({super.key, required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < MarketFeed.symbols.length; i++) {
      final symbol = MarketFeed.symbols[i];
      if (i > 0) rows.add(const Divider());
      rows.add(
        QuoteTile(
          key: ValueKey(symbol),
          symbol: symbol,
          quote: app.market.quotes[symbol]!,
          history: app.market.history[symbol]!,
          onTap: () => openTicket(context, app, symbol),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _WalletHero(app: app),
        const SizedBox(height: 22),
        Text('Live market', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('10 NSE equities · simulated feed', style: AppStyles.caption),
        const SizedBox(height: 12),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: rows),
        ),
      ],
    );
  }
}

class _WalletHero extends StatelessWidget {
  const _WalletHero({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      gradient: AppColors.heroGradient,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'AVAILABLE CASH',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
              const Spacer(),
              LivePill(feed: app.market),
            ],
          ),
          const SizedBox(height: 10),
          ListenableBuilder(
            listenable: app.store,
            builder: (_, __) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                money(app.store.balance),
                style: AppStyles.bigNumber.copyWith(color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'FEED SPEED',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<int>(
            valueListenable: app.market.ticksPerSecond,
            builder: (_, tps, __) => Row(
              children: [
                _SpeedChip(
                  label: 'Normal · ${MarketFeed.normalTps}/s',
                  selected: tps == MarketFeed.normalTps,
                  onTap: () =>
                      app.market.ticksPerSecond.value = MarketFeed.normalTps,
                ),
                const SizedBox(width: 8),
                _SpeedChip(
                  label: 'Stress · ${MarketFeed.stressTps}/s',
                  selected: tps == MarketFeed.stressTps,
                  onTap: () =>
                      app.market.ticksPerSecond.value = MarketFeed.stressTps,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeedChip extends StatelessWidget {
  const _SpeedChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: selected ? AppColors.gold : Colors.white.withValues(alpha: .20),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    ),
  );
}
