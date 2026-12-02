import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/models.dart';
import '../services/market_feed.dart';

/// Bordered surface. Solid cards use [Material] so ink splashes from child
/// InkWells stay visible; gradient cards are purely decorative.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.gradient,
  });
  final Widget child;
  final EdgeInsets padding;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: AppColors.border),
    );
    if (gradient != null) {
      return Container(
        padding: padding,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        ),
        child: child,
      );
    }
    return Material(
      color: AppColors.surface,
      elevation: 2,
      shadowColor: AppColors.ink.withValues(alpha: .06),
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Compact official company mark, with the original monogram as a safe fallback.
class StockBadge extends StatelessWidget {
  const StockBadge({super.key, required this.symbol, this.size = 42});
  final String symbol;
  final double size;

  static const _logos = <String, String>{
    'RELIANCE': 'assets/company_logos/reliance.png',
    'TCS': 'assets/company_logos/tcs.png',
    'INFY': 'assets/company_logos/infy.png',
    'HDFCBANK': 'assets/company_logos/hdfcbank.png',
    'ICICIBANK': 'assets/company_logos/icicibank.png',
    'SBIN': 'assets/company_logos/sbin.png',
    'ITC': 'assets/company_logos/itc.png',
    'LT': 'assets/company_logos/lt.png',
    'BHARTIARTL': 'assets/company_logos/bhartiartl.png',
    'AXISBANK': 'assets/company_logos/axisbank.png',
  };

  @override
  Widget build(BuildContext context) {
    final color = AppColors.stockColor(symbol);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .15),
        borderRadius: BorderRadius.circular(size * .32),
        border: Border.all(color: color.withValues(alpha: .4)),
      ),
      child: Image.asset(
        _logos[symbol]!,
        width: size * .68,
        height: size * .68,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Text(
          symbol.substring(0, 2),
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: size * .34,
            letterSpacing: .4,
          ),
        ),
      ),
    );
  }
}

/// Change and change % with a direction arrow, coloured gain/loss.
class DeltaText extends StatelessWidget {
  const DeltaText({
    super.key,
    required this.change,
    required this.basisPoints,
    this.align = TextAlign.end,
    this.fontSize = 12,
  });
  final int change, basisPoints;
  final TextAlign align;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final color = change > 0
        ? AppColors.gain
        : change < 0
            ? AppColors.loss
            : AppColors.textMuted;
    final arrow = change > 0 ? '▲' : (change < 0 ? '▼' : '•');
    return Text(
      '$arrow ${money(change.abs())} (${percent(basisPoints.abs())})',
      textAlign: align,
      maxLines: 1,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Minimal line chart of recent prices.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    required this.color,
    this.width = 52,
    this.height = 26,
  });
  final List<int> values;
  final Color color;
  final double width, height;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size(width, height),
          painter: _SparkPainter(values, color),
        ),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color);
  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    var low = values.first, high = values.first;
    for (final v in values) {
      if (v < low) low = v;
      if (v > high) high = v;
    }
    final span = high == low ? 1 : high - low;
    final step = size.width / (values.length - 1);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i * step;
      final y = size.height - 2 - (values[i] - low) / span * (size.height - 4);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .26), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) => true;
}

/// One live price row. It listens to a single symbol's [quote] so a tick only
/// rebuilds this row, and flashes green/red only when the price really moved.
class QuoteTile extends StatefulWidget {
  const QuoteTile({
    super.key,
    required this.symbol,
    required this.quote,
    required this.history,
    required this.onTap,
    this.trailing,
  });
  final String symbol;
  final ValueListenable<Quote> quote;
  final List<int> history;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  State<QuoteTile> createState() => _QuoteTileState();
}

class _QuoteTileState extends State<QuoteTile> {
  int _flash = 0; // 1 up, -1 down, 0 idle
  Timer? _clear;

  @override
  void initState() {
    super.initState();
    widget.quote.addListener(_onTick);
  }

  @override
  void didUpdateWidget(QuoteTile old) {
    super.didUpdateWidget(old);
    if (old.quote != widget.quote) {
      old.quote.removeListener(_onTick);
      widget.quote.addListener(_onTick);
    }
  }

  @override
  void dispose() {
    _clear?.cancel();
    widget.quote.removeListener(_onTick);
    super.dispose();
  }

  void _onTick() {
    setState(() => _flash = widget.quote.value.direction);
    _clear?.cancel();
    _clear = Timer(const Duration(milliseconds: 420), () {
      if (mounted) setState(() => _flash = 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.quote.value;
    final flashColor = _flash > 0
        ? AppColors.gain.withValues(alpha: .13)
        : _flash < 0
            ? AppColors.loss.withValues(alpha: .13)
            : Colors.transparent;
    final priceColor = _flash > 0
        ? AppColors.gain
        : _flash < 0
            ? AppColors.loss
            : AppColors.textPrimary;

    return RepaintBoundary(
      child: InkWell(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          color: flashColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: LayoutBuilder(builder: (context, constraints) {
            final minWidth = widget.trailing == null ? 300 : 360;
            final showSpark = constraints.maxWidth >= minWidth;
            return Row(children: [
              StockBadge(symbol: widget.symbol),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.symbol,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyles.symbol,
                    ),
                    const SizedBox(height: 2),
                    Text('NSE · EQ', style: AppStyles.caption),
                  ],
                ),
              ),
              if (showSpark) ...[
                Sparkline(
                  values: widget.history,
                  color: q.change >= 0 ? AppColors.gain : AppColors.loss,
                ),
                const SizedBox(width: 12),
              ],
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    money(q.last),
                    style: AppStyles.price.copyWith(color: priceColor),
                  ),
                  const SizedBox(height: 2),
                  DeltaText(change: q.change, basisPoints: q.changePercent),
                ],
              ),
              if (widget.trailing != null) ...[
                const SizedBox(width: 4),
                widget.trailing!,
              ],
            ]);
          }),
        ),
      ),
    );
  }
}

/// Pulsing "LIVE" badge that shows the current feed rate.
class LivePill extends StatefulWidget {
  const LivePill({super.key, required this.feed});
  final MarketFeed feed;

  @override
  State<LivePill> createState() => _LivePillState();
}

class _LivePillState extends State<LivePill> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .22),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          FadeTransition(
            opacity: Tween<double>(begin: .3, end: 1).animate(_pulse),
            child: Container(
              width: 8,
              height: 8,
              decoration:  BoxDecoration(
                color: AppColors.gain,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 7),
          ValueListenableBuilder<int>(
            valueListenable: widget.feed.ticksPerSecond,
            builder: (_, tps, __) => Text(
              'LIVE · $tps ticks/s',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: .6,
                color: Colors.white,
              ),
            ),
          ),
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });
  final IconData icon;
  final String title, message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.gold.withValues(alpha: .25),
                      AppColors.cyan.withValues(alpha: .12),
                    ],
                  ),
                  border: Border.all(color: AppColors.gold.withValues(alpha: .35)),
                ),
                child: Icon(icon, color: AppColors.gold, size: 30),
              ),
              const SizedBox(height: 18),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (action != null) ...[const SizedBox(height: 20), action!],
            ],
          ),
        ),
      );
}
