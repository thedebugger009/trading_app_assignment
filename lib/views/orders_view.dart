import 'package:flutter/material.dart';

import '../controllers/app_controller.dart';
import '../core/app_theme.dart';
import '../models/models.dart';
import '../widgets/trade_widgets.dart';

/// Persisted order history, newest first.
class OrdersView extends StatelessWidget {
  const OrdersView({super.key, required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order history')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: app.store,
          builder: (context, _) {
            final orders = app.store.orders;
            if (orders.isEmpty) {
              return const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No orders yet',
                message: 'Executed buy and sell orders will appear here.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _OrderCard(order: orders[i]),
            );
          },
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final color = order.isBuy ? AppColors.gain : AppColors.loss;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        StockBadge(symbol: order.symbol),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(order.symbol, style: AppStyles.symbol),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  order.isBuy ? 'BUY' : 'SELL',
                  style: TextStyle(
                    color: color,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .8,
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 3),
            Text(formatDateTime(order.time), style: AppStyles.caption),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(money(order.value), style: AppStyles.price),
          const SizedBox(height: 3),
          Text('${order.quantity} × ${money(order.price)}', style: AppStyles.caption),
        ]),
      ]),
    );
  }
}
