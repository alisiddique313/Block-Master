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
    if (item == 0) {
      path
        ..moveTo(w * .50, h * .06)
        ..lineTo(w * .90, h * .34)
        ..lineTo(w * .74, h * .92)
        ..lineTo(w * .26, h * .92)
        ..lineTo(w * .10, h * .34)
        ..close();
    } else if (item == 1) {
      path
        ..moveTo(w * .50, h * .06)
        ..lineTo(w * .92, h * .38)
        ..lineTo(w * .50, h * .94)
        ..lineTo(w * .08, h * .38)
        ..close();
    } else {
      path
        ..moveTo(w * .28, h * .08)
        ..lineTo(w * .78, h * .16)
        ..lineTo(w * .94, h * .52)
        ..lineTo(w * .70, h * .92)
        ..lineTo(w * .22, h * .86)
        ..lineTo(w * .08, h * .42)
        ..close();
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
    final facet = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = Colors.white.withValues(alpha: .55);
    canvas.drawLine(Offset(w * .50, h * .08), Offset(w * .50, h * .90), facet);
    canvas.drawLine(Offset(w * .12, h * .38), Offset(w * .88, h * .38), facet);
    canvas.drawCircle(
      Offset(w * .34, h * .26),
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
              color: glow.withValues(alpha: .34),
              blurRadius: size * .42,
              spreadRadius: 0.5,
            ),
          ],
        ),
        child: CustomPaint(painter: CollectiblePainter(item: item)),
      ),
    );
  }
}
