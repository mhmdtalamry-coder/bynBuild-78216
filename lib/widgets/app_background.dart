import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// خلفية متدرجة جذابة تُستخدم في شاشات الدخول والتسجيل.
class GradientBackground extends StatelessWidget {
  final Widget child;
  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.gradient),
      child: Stack(
        children: [
          Positioned(
            top: -60,
            left: -40,
            child: _bubble(140),
          ),
          Positioned(
            bottom: -50,
            right: -30,
            child: _bubble(180),
          ),
          Positioned(
            top: 120,
            right: -60,
            child: _bubble(100),
          ),
          SafeArea(child: child),
        ],
      ),
    );
  }

  Widget _bubble(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.07),
      ),
    );
  }
}

/// خلفية خفيفة لشاشة الدردشة تشبه ورق الجدران مع نقش هادئ.
class ChatWallpaper extends StatelessWidget {
  final Widget child;
  const ChatWallpaper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: dark ? AppColors.bgDark : AppColors.bgLight,
      child: CustomPaint(
        painter: _DoodlePainter(dark: dark),
        child: child,
      ),
    );
  }
}

class _DoodlePainter extends CustomPainter {
  final bool dark;
  _DoodlePainter({required this.dark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (dark ? AppColors.accent : AppColors.primary).withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    const step = 70.0;
    for (double y = 0; y < size.height; y += step) {
      for (double x = 0; x < size.width; x += step) {
        final offsetX = ((y ~/ step) % 2 == 0) ? x : x + step / 2;
        canvas.drawCircle(Offset(offsetX, y), 10, paint);
        canvas.drawLine(
          Offset(offsetX - 6, y + 18),
          Offset(offsetX + 6, y + 18),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DoodlePainter oldDelegate) => oldDelegate.dark != dark;
}
