import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/app_models.dart';

class CompassMascot extends StatelessWidget {
  final double size;
  final double needleAngle;

  const CompassMascot({
    super.key,
    this.size = 96,
    this.needleAngle = 0.4,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF355E50), AppColors.primaryDark],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.28),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: AppColors.gold, width: size * 0.045),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: size * 0.08,
            child: Text(
              'N',
              style: TextStyle(
                color: AppColors.gold,
                fontWeight: FontWeight.w900,
                fontSize: size * 0.14,
              ),
            ),
          ),
          Transform.rotate(
            angle: needleAngle,
            child: CustomPaint(
              size: Size(size * 0.56, size * 0.56),
              painter: _CompassNeedlePainter(),
            ),
          ),
          Positioned(
            top: size * 0.34,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _eye(size),
                SizedBox(width: size * 0.16),
                _eye(size),
              ],
            ),
          ),
          Container(
            width: size * 0.11,
            height: size * 0.11,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _eye(double s) {
    return Container(
      width: s * 0.09,
      height: s * 0.09,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Container(
          width: s * 0.045,
          height: s * 0.045,
          decoration: const BoxDecoration(
            color: AppColors.primaryDark,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

class _CompassNeedlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final north = Path()
      ..moveTo(cx, 0)
      ..lineTo(cx + size.width * 0.15, cy)
      ..lineTo(cx - size.width * 0.15, cy)
      ..close();
    final south = Path()
      ..moveTo(cx, size.height)
      ..lineTo(cx + size.width * 0.15, cy)
      ..lineTo(cx - size.width * 0.15, cy)
      ..close();

    canvas.drawPath(north, Paint()..color = AppColors.accent);
    canvas.drawPath(south, Paint()..color = const Color(0xFFE5DFD5));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;
  const SplashScreen({super.key, required this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    Future.delayed(const Duration(milliseconds: 1850), () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (_, __) {
                final angle = math.sin(_controller.value * math.pi * 2) * 0.45;
                final bounce = math.sin(_controller.value * math.pi) * 8;
                return Transform.translate(
                  offset: Offset(0, -bounce),
                  child: CompassMascot(size: 118, needleAngle: angle),
                );
              },
            ),
            const SizedBox(height: 26),
            const Text(
              'Искра Дня',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '90 дней • 90 стран • 90 шагов к себе',
              style: TextStyle(
                color: Colors.white.withOpacity(0.82),
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
