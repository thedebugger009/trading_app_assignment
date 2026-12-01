import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/app_controller.dart';
import '../../core/app_theme.dart';
import '../../models/models.dart';
import '../../widgets/trade_widgets.dart';
import '../market/market_view.dart' show openTicket;

/// Portfolio with live P&L.
///
/// Rebuild strategy (nothing rebuilds per tick except what really changed):
///  * every row listens to its own symbol's quote,
///  * the summary listens to the quotes of the held symbols only,
///  * the list order is recomputed on the feed's throttled `revision` and the
///    screen is rebuilt only if the order actually changed.
class HoldingsView extends StatefulWidget {
  const HoldingsView({super.key, required this.app});
  final AppController app;

  @override
  State<HoldingsView> createState() => _HoldingsViewState();
}

class _HoldingsViewState extends State<HoldingsView> {
  AppController get app => widget.app;
  List<String> _order = const [];

  @override
  void initState() {
    super.initState();
    app.market.revision.addListener(_onRevision);
  }

  @override
  void dispose() {
    app.market.revision.removeListener(_onRevision);
    super.dispose();
  }

  void _onRevision() {
    final next = _computeOrder();
    if (!listEquals(next, _order)) setState(() => _order = next);
  }

  List<String> _computeOrder() {
    final sort = app.holdingSort.value;
    final items = app.store.holdings.values.toList();
    int ltp(Holding h) => app.ltp(h.symbol);
    items.sort((a, b) {
      final primary = switch (sort) {
        HoldingSort.symbol => a.symbol.compareTo(b.symbol),
        HoldingSort.value =>
          b.currentValue(ltp(b)).compareTo(a.currentValue(ltp(a))),
        HoldingSort.pnl => b.pnl(ltp(b)).compareTo(a.pnl(ltp(a))),
      };
      // Stable tie-break so equal rows never jitter.
      return primary != 0 ? primary : a.symbol.compareTo(b.symbol);
    });
    return [for (final h in items) h.symbol];
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final sort = app.holdingSort.value; // subscribes Obx
      return ListenableBuilder(
        listenable: app.store,
        builder: (context, _) {
          _order = _computeOrder();
          final symbols = _order;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _Summary(app: app, symbols: symbols),
              const SizedBox(height: 22),
              Row(children: [
                Text('Your holdings', style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                for (final option in HoldingSort.values) ...[
                  _SortChip(
                    label: switch (option) {
                      HoldingSort.pnl => 'P&L',
                      HoldingSort.symbol => 'Symbol',
                      HoldingSort.value => 'Value',
                    },
                    selected: option == sort,
                    onTap: () => app.holdingSort.value = option,
                  ),
                  if (option != HoldingSort.values.last) const SizedBox(width: 6),
                ],
              ]),
              const SizedBox(height: 12),
              if (symbols.isEmpty)
                const AppCard(
                  child: EmptyState(
                    icon: Icons.pie_chart_outline_rounded,
                    title: 'No holdings yet',
                    message:
                        'Place your first market order from Watchlists or Market.',
                  ),
                )
              else
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(children: [
                    for (var i = 0; i < symbols.length; i++) ...[
                      if (i > 0) const Divider(),
                      _HoldingTile(
                        key: ValueKey(symbols[i]),
                        app: app,
                        symbol: symbols[i],
                        onTap: () => openTicket(context, app, symbols[i]),
                      ),
                    ],
                  ]),
                ),
            ],
          );
        },
      );
    });
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.app, required this.symbols});
  final AppController app;
  final List<String> symbols;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      gradient: AppColors.heroGradient,
      padding: const EdgeInsets.all(20),
      child: ListenableBuilder(
        listenable: Listenable.merge([
          for (final s in symbols) app.market.quotes[s]!,
        ]),
        builder: (_, __) {
          var invested = 0, current = 0;
          for (final s in symbols) {
            final holding = app.store.holdings[s]!;
            invested += holding.invested;
            current += holding.currentValue(app.ltp(s));
          }
          final pnl = current - invested;
          final basisPoints = invested == 0 ? 0 : divRound(pnl * 10000, invested);
          final color = pnl > 0
              ? AppColors.gain
              : pnl < 0
                  ? AppColors.loss
                  : Colors.white;

          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text(
              'TOTAL P&L',
              style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                money(pnl, signed: true),
                style: AppStyles.bigNumber.copyWith(color: color),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .20),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${pnl >= 0 ? '▲' : '▼'} ${percent(basisPoints, signed: true)}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: _stat('INVESTED', money(invested))),
              Expanded(child: _stat('CURRENT VALUE', money(current))),
            ]),
          ]);
        },
      ),
    );
  }

  Widget _stat(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppStyles.number.copyWith(fontSize: 16, color: Colors.white)),
          ),
        ],
      );
}

class _SortChip extends StatelessWidget {
  const _SortChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppColors.gold : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? AppColors.gold : AppColors.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.ink : AppColors.textMuted,
            ),
          ),
        ),
      );
}

/// One holding row. Listens only to its own quote.
class _HoldingTile extends StatelessWidget {
  const _HoldingTile({
    super.key,
    required this.app,
    required this.symbol,
    required this.onTap,
  });
  final AppController app;
  final String symbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Quote>(
      valueListenable: app.market.quotes[symbol]!,
      builder: (context, quote, _) {
        final holding = app.store.holdings[symbol];
        if (holding == null) return const SizedBox.shrink();
        final pnl = holding.pnl(quote.last);
        return InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              StockBadge(symbol: symbol),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(symbol, style: AppStyles.symbol),
                  const SizedBox(height: 3),
                  Text(
                    'Qty ${holding.quantity} · Avg ${money(holding.averagePrice)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyles.caption,
                  ),
                  const SizedBox(height: 1),
                  Text('LTP ${money(quote.last)}', style: AppStyles.caption),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(money(holding.currentValue(quote.last)), style: AppStyles.price),
                const SizedBox(height: 3),
                DeltaText(change: pnl, basisPoints: holding.pnlBasisPoints(quote.last)),
              ]),
            ]),
          ),
        );
      },
    );
  }
}
