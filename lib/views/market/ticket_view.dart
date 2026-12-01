import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controllers/app_controller.dart';
import '../../core/app_theme.dart';
import '../../models/models.dart';
import '../../services/order_validator.dart';
import '../../widgets/trade_widgets.dart';

class TicketView extends StatefulWidget {
  const TicketView({super.key, required this.symbol, required this.app});
  final String symbol;
  final AppController app;

  @override
  State<TicketView> createState() => _TicketViewState();
}

class _TicketViewState extends State<TicketView> {
  final TextEditingController _quantity = TextEditingController(text: '1');
  bool _isBuy = true;
  bool _submitting = false;
  String? _submitError;

  AppController get app => widget.app;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  int get _held => app.store.holdings[widget.symbol]?.quantity ?? 0;

  OrderCheck _check(int price) => OrderValidator.check(
        input: _quantity.text,
        isBuy: _isBuy,
        price: price,
        balance: app.store.balance,
        held: _held,
      );

  void _setQuantity(int value) => setState(() {
        _quantity.text = '$value';
        _quantity.selection = TextSelection.collapsed(offset: _quantity.text.length);
        _submitError = null;
      });

  void _step(int delta) {
    final current = int.tryParse(_quantity.text.trim()) ?? 0;
    final next = current + delta;
    if (next >= 1 && next <= OrderValidator.maxQuantity) _setQuantity(next);
  }

  Future<void> _submit() async {
    if (_submitting) return;
    // Re-validate against the price at the moment of submission.
    final check = _check(app.ltp(widget.symbol));
    if (!check.isValid) {
      setState(() => _submitError = check.error);
      return;
    }
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    final result = await app.placeOrder(
      symbol: widget.symbol,
      quantity: check.quantity!,
      isBuy: _isBuy,
    );
    if (!mounted) return;
    final order = result.order;
    if (order == null) {
      setState(() {
        _submitting = false;
        _submitError = result.error;
      });
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => OrderConfirmationView(order: order, balance: app.store.balance),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order ticket')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: constraints.maxWidth > 600 ? 80 : 16,
              vertical: 8,
            ),
            // Rebuilds on every tick of this symbol only: live LTP, projected
            // value and validation all follow the price.
            child: ValueListenableBuilder<Quote>(
              valueListenable: app.market.quotes[widget.symbol]!,
              builder: (context, quote, _) => _content(context, quote),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, Quote quote) {
    final price = quote.last;
    final check = _check(price);
    final quantity = check.quantity ?? 0;
    final value = quantity * price;
    final typed = _quantity.text.trim().isNotEmpty;
    final inlineError = (typed ? check.error : null) ?? _submitError;
    final sideColor = _isBuy ? AppColors.gain : AppColors.loss;
    final balance = app.store.balance;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _header(quote),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(child: _sideButton('BUY', true)),
        const SizedBox(width: 10),
        Expanded(child: _sideButton('SELL', false)),
      ]),
      const SizedBox(height: 22),
      const Text('QUANTITY', style: AppStyles.label),
      const SizedBox(height: 8),
      Row(children: [
        _stepButton(Icons.remove_rounded, () => _step(-1)),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: _quantity,
            textAlign: TextAlign.center,
            style: AppStyles.number.copyWith(fontSize: 22),
            keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]'))],
            onChanged: (_) => setState(() => _submitError = null),
            decoration: const InputDecoration(hintText: '0'),
          ),
        ),
        const SizedBox(width: 10),
        _stepButton(Icons.add_rounded, () => _step(1)),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final q in const [1, 5, 10, 25, 50]) _quickChip('$q', () => _setQuantity(q)),
        if (!_isBuy && _held > 0) _quickChip('Max $_held', () => _setQuantity(_held)),
      ]),
      if (inlineError != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.loss),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                inlineError,
                style: const TextStyle(color: AppColors.loss, fontWeight: FontWeight.w600),
              ),
            ),
          ]),
        ),
      const SizedBox(height: 20),
      AppCard(
        child: Column(children: [
          _line('Live price', money(price)),
          const SizedBox(height: 10),
          _line('Quantity', quantity == 0 ? '—' : '$quantity'),
          const Divider(height: 26),
          _line('Order value', quantity == 0 ? '—' : money(value), big: true),
          const SizedBox(height: 12),
          _line(
            _isBuy ? 'Available balance' : 'Shares held',
            _isBuy ? money(balance) : '$_held',
          ),
          if (check.isValid) ...[
            const SizedBox(height: 10),
            _line(
              'Balance after order',
              money(_isBuy ? balance - value : balance + value),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 22),
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: sideColor,
          foregroundColor: AppColors.ink,
          disabledBackgroundColor: AppColors.surfaceHigh,
          disabledForegroundColor: AppColors.textMuted,
        ),
        onPressed: check.isValid && !_submitting ? _submit : null,
        child: _submitting
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.ink),
              )
            : Text(
                check.isValid
                    ? '${_isBuy ? 'Buy' : 'Sell'} ${widget.symbol} · ${money(value)}'
                    : '${_isBuy ? 'Buy' : 'Sell'} ${widget.symbol}',
              ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Market order · executes at the live price at the moment you submit.',
        textAlign: TextAlign.center,
        style: AppStyles.caption,
      ),
      const SizedBox(height: 12),
    ]);
  }

  Widget _header(Quote quote) {
    final color = quote.direction > 0
        ? AppColors.gain
        : quote.direction < 0
            ? AppColors.loss
            : AppColors.textPrimary;
    return AppCard(
      child: Row(children: [
        StockBadge(symbol: widget.symbol, size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.symbol, style: AppStyles.symbol.copyWith(fontSize: 19)),
            const SizedBox(height: 2),
            const Text('NSE · Market order', style: AppStyles.caption),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(money(quote.last), style: AppStyles.price.copyWith(fontSize: 22, color: color)),
          const SizedBox(height: 3),
          DeltaText(change: quote.change, basisPoints: quote.changePercent),
        ]),
      ]),
    );
  }

  Widget _sideButton(String label, bool buy) {
    final selected = _isBuy == buy;
    final color = buy ? AppColors.gain : AppColors.loss;
    return GestureDetector(
      onTap: () => setState(() {
        _isBuy = buy;
        _submitError = null;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: .18) : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: selected ? color : AppColors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _stepButton(IconData icon, VoidCallback onTap) => Material(
        color: AppColors.surfaceHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          onTap: onTap,
          child: SizedBox(width: 52, height: 56, child: Icon(icon, color: AppColors.gold)),
        ),
      );

  Widget _quickChip(String label, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(label, style: AppStyles.number.copyWith(fontSize: 13)),
        ),
      );

  Widget _line(String label, String value, {bool big = false}) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
          Text(
            value,
            style: big
                ? AppStyles.number.copyWith(fontSize: 20, color: AppColors.gold)
                : AppStyles.number,
          ),
        ],
      );
}

class OrderConfirmationView extends StatelessWidget {
  const OrderConfirmationView({super.key, required this.order, required this.balance});
  final Order order;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final color = order.isBuy ? AppColors.gain : AppColors.loss;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 650),
                curve: Curves.elasticOut,
                builder: (_, t, child) => Transform.scale(scale: t, child: child),
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: .15),
                    border: Border.all(color: color, width: 2),
                  ),
                  child: Icon(Icons.check_rounded, size: 46, color: color),
                ),
              ),
              const SizedBox(height: 22),
              Text('Order executed', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(
                '${order.isBuy ? 'Bought' : 'Sold'} ${order.quantity} share${order.quantity == 1 ? '' : 's'} of ${order.symbol}',
                style: const TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 24),
              AppCard(
                child: Column(children: [
                  Text(money(order.value), style: AppStyles.bigNumber.copyWith(fontSize: 30)),
                  const SizedBox(height: 4),
                  Text('at ${money(order.price)} per share', style: AppStyles.caption),
                  const Divider(height: 28),
                  _row('Side', order.isBuy ? 'BUY' : 'SELL', valueColor: color),
                  const SizedBox(height: 10),
                  _row('Time', formatDateTime(order.time)),
                  const SizedBox(height: 10),
                  _row('Wallet balance', money(balance)),
                ]),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () {
                  Get.find<AppController>().selectedTab.value = 2;
                  Navigator.of(context).pop();
                },
                child: const Text('View holdings'),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
          Text(value, style: AppStyles.number.copyWith(color: valueColor)),
        ],
      );
}
