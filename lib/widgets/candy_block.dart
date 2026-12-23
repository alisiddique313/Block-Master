// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

class CandyBlock extends StatelessWidget {
  const CandyBlock({
    super.key,
    required this.color,
    this.size,
    this.child,
  });

  final Color color;
  final double? size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final painted = CustomPaint(
      painter: CandyBlockPainter(color: color),
      child: child ?? const SizedBox.expand(),
    );
    if (size == null) return painted;
    return SizedBox(width: size, height: size, child: painted);
  }
}

class CandyBlockPainter extends CustomPainter {
  const CandyBlockPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final radius = Radius.circular(size.shortestSide * .22);
    final outer = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(
      outer,
      Paint()..color = Color.lerp(color, Colors.black, .22)!,
    );
    final face = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * .04,
        size.height * .03,
        size.width * .92,
        size.height * .86,
      ),
      Radius.circular(size.shortestSide * .18),
    );
    canvas.drawRRect(
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, .34)!,
            color,
            Color.lerp(color, Colors.black, .10)!,
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .16,
          size.height * .10,
          size.width * .68,
          size.height * .22,
        ),
        Radius.circular(size.shortestSide * .12),
      ),
      Paint()..color = Colors.white.withValues(alpha: .28),
    );
  }

  @override
  bool shouldRepaint(covariant CandyBlockPainter oldDelegate) =>
      oldDelegate.color != color;
}
