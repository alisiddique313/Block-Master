// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import 'collectible.dart';

class CollectiblePainter extends CustomPainter {
  const CollectiblePainter({required this.item});
  final int item;

  @override
  void paint(Canvas canvas, Size size) {
    final definition = collectibleAt(item);
    final w = size.width;
    final h = size.height;
    final path = Path();
    switch (definition.type) {
      case CollectibleType.ruby:
        path
          ..moveTo(w * .50, h * .08)
          ..lineTo(w * .62, h * .36)
          ..lineTo(w * .92, h * .38)
          ..lineTo(w * .68, h * .56)
          ..lineTo(w * .78, h * .88)
          ..lineTo(w * .50, h * .70)
          ..lineTo(w * .22, h * .88)
          ..lineTo(w * .32, h * .56)
          ..lineTo(w * .08, h * .38)
          ..lineTo(w * .38, h * .36)
          ..close();
      case CollectibleType.amber:
        path
          ..moveTo(w * .50, h * .08)
          ..lineTo(w * .90, h * .38)
          ..lineTo(w * .74, h * .90)
          ..lineTo(w * .26, h * .90)
          ..lineTo(w * .10, h * .38)
          ..close();
      case CollectibleType.sapphire:
        path
          ..moveTo(w * .50, h * .06)
          ..lineTo(w * .92, h * .38)
          ..lineTo(w * .50, h * .94)
          ..lineTo(w * .08, h * .38)
          ..close();
      case CollectibleType.emerald:
        path
          ..moveTo(w * .50, h * .08)
          ..lineTo(w * .88, h * .28)
          ..lineTo(w * .88, h * .72)
          ..lineTo(w * .50, h * .92)
          ..lineTo(w * .12, h * .72)
          ..lineTo(w * .12, h * .28)
          ..close();
      case CollectibleType.amethyst:
        path
          ..moveTo(w * .50, h * .06)
          ..lineTo(w * .84, h * .28)
          ..lineTo(w * .72, h * .92)
          ..lineTo(w * .28, h * .92)
          ..lineTo(w * .16, h * .28)
          ..close();
      case CollectibleType.gold:
        path.addOval(Rect.fromCircle(
          center: Offset(w * .50, h * .50),
          radius: w * .40,
        ));
    }
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [definition.highlight, definition.color, definition.shadow],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: .78),
    );
    canvas.drawCircle(
      Offset(w * .34, h * .28),
      w * .055,
      Paint()..color = Colors.white.withValues(alpha: .9),
    );
  }

  @override
  bool shouldRepaint(covariant CollectiblePainter oldDelegate) =>
      oldDelegate.item != item;
}

class CollectibleToken extends StatelessWidget {
  const CollectibleToken({super.key, required this.item, required this.size});
  final int item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final glow = collectibleAt(item).color;
    return SizedBox(
      width: size * 1.3,
      height: size * 1.3,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: glow.withValues(alpha: .46),
              blurRadius: size * .55,
              spreadRadius: 1,
            ),
          ],
        ),
        child: CustomPaint(painter: CollectiblePainter(item: item)),
      ),
    );
  }
}

class ShrinkingCollectible extends StatelessWidget {
  const ShrinkingCollectible({
    super.key,
    required this.item,
    required this.size,
  });

  final int item;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 1, end: .08),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInCubic,
      builder: (context, scale, child) => Opacity(
        opacity: (scale * 1.15).clamp(0.0, 1.0),
        child: Transform.scale(scale: scale, child: child),
      ),
      child: CollectibleToken(item: item, size: size),
    );
  }
}

class StoneBlockPainter extends CustomPainter {
  const StoneBlockPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final radius = Radius.circular(size.shortestSide * .18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = const Color(0xFF6E7788),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .05,
          size.height * .04,
          size.width * .90,
          size.height * .86,
        ),
        Radius.circular(size.shortestSide * .14),
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD5DBE4), Color(0xFF9AA3B2), Color(0xFF7C8594)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .16,
          size.height * .10,
          size.width * .68,
          size.height * .18,
        ),
        Radius.circular(size.shortestSide * .10),
      ),
      Paint()..color = Colors.white.withValues(alpha: .28),
    );
  }

  @override
  bool shouldRepaint(covariant StoneBlockPainter oldDelegate) => false;
}
