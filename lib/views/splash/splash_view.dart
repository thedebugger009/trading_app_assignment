import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../shell/trading_home_view.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with TickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  late final AnimationController _orbital = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2100), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, __, ___) => const TradingHome(),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _entrance.dispose();
    _orbital.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.canvas,
    body: SafeArea(
      child: Stack(
        children: [
          _BackgroundGlow(
            alignment: Alignment(-1.15, -1.1),
            color: AppPalette.isDark
                ? const Color(0xFF1C2442)
                : const Color(0xFFECE9FF),
          ),
          _BackgroundGlow(
            alignment: Alignment(1.1, 1.1),
            color: AppPalette.isDark
                ? const Color(0xFF123A3B)
                : const Color(0xFFE3F4EE),
          ),
          Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([_entrance, _orbital]),
              builder: (context, _) {
                final progress = Curves.easeOutCubic.transform(_entrance.value);
                return Opacity(
                  opacity: progress,
                  child: Transform.translate(
                    offset: Offset(0, 22 * (1 - progress)),
                    child: Transform.scale(
                      scale:
                          .88 +
                          (.12 * Curves.easeOutBack.transform(_entrance.value)),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _OrbitMark(turns: _orbital.value),
                          const SizedBox(height: 24),
                          Text(
                            'MERIDIAN',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 4.2,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Trade with clarity',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 30),
                          SizedBox(
                            width: 108,
                            child: LinearProgressIndicator(
                              minHeight: 4,
                              borderRadius: BorderRadius.circular(9),
                              backgroundColor: AppColors.border,
                              valueColor: AlwaysStoppedAnimation(
                                AppColors.cyan,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class _OrbitMark extends StatelessWidget {
  const _OrbitMark({required this.turns});
  final double turns;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 186,
    height: 186,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Transform.rotate(
          angle: turns * 6.283,
          child: Container(
            width: 182,
            height: 182,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.cyan.withValues(alpha: .26),
                width: 1.5,
              ),
            ),
          ),
        ),
        Container(
          width: 158,
          height: 158,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.indigo.withValues(alpha: .14),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/app_logo/app_logo.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Icon(
                Icons.show_chart_rounded,
                color: AppColors.cyan,
                size: 64,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _BackgroundGlow extends StatelessWidget {
  const _BackgroundGlow({required this.alignment, required this.color});
  final Alignment alignment;
  final Color color;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: Container(
      width: 280,
      height: 280,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    ),
  );
}
