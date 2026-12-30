// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/theme/block_theme.dart';
import 'candy_block.dart';

class BlockMasterLogo extends StatelessWidget {
  const BlockMasterLogo({
    super.key,
    this.size = 156,
    this.showCrown = true,
  });

  final double size;
  final bool showCrown;

  @override
  Widget build(BuildContext context) {
    const borderWidth = 1.4;
    final gap = size * .045;
    final inner = size - gap * 2 - borderWidth * 2;
    final cell = (inner - gap) / 2;
    final crownCell = size * .13;
    return SizedBox(
      width: size,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showCrown) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CandyBlock(color: palette[5], size: crownCell * .78),
                SizedBox(width: gap * .7),
                CandyBlock(color: const Color(0xFFFFD15A), size: crownCell),
                SizedBox(width: gap * .7),
                CandyBlock(color: palette[5], size: crownCell * .78),
              ],
            ),
            SizedBox(height: gap * 1.1),
          ],
          Container(
            padding: EdgeInsets.all(gap),
            decoration: BoxDecoration(
              color: navyDeep,
              borderRadius: BorderRadius.circular(size * .16),
              border: Border.all(
                color: Colors.white.withValues(alpha: .16),
                width: borderWidth,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .28),
                  blurRadius: size * .12,
                  offset: Offset(0, size * .04),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CandyBlock(color: palette[5], size: cell),
                    SizedBox(width: gap),
                    CandyBlock(color: palette[0], size: cell),
                  ],
                ),
                SizedBox(height: gap),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CandyBlock(color: palette[2], size: cell),
                    SizedBox(width: gap),
                    CandyBlock(color: palette[3], size: cell),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BlockMasterWordmark extends StatelessWidget {
  const BlockMasterWordmark({
    super.key,
    this.fontSize = 32,
    this.compact = false,
  });

  final double fontSize;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'BLOCK MASTER',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: compact ? 1.1 : 1.6,
            height: 1,
          ),
        ),
        SizedBox(height: compact ? 4 : 8),
        Container(
          width: compact ? 42 : 64,
          height: 3,
          decoration: BoxDecoration(
            color: const Color(0xFFFFD15A),
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ],
    );
  }
}

class BlockMasterSplashTitle extends StatelessWidget {
  const BlockMasterSplashTitle({super.key, this.fontSize = 38});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('splash-title'),
      mainAxisSize: MainAxisSize.min,
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFFFE7A3),
              Color(0xFFFFC14D),
            ],
          ).createShader(bounds),
          child: Text(
            'BLOCK MASTER',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 3.4,
              height: 1,
              shadows: const [
                Shadow(
                  color: Color(0xAA1A1448),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: const Color(0x66FFE08A)),
          ),
          child: const Text(
            'PUZZLE  •  BLAST  •  COLLECT',
            style: TextStyle(
              color: Color(0xFFFFE7A3),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
            ),
          ),
        ),
      ],
    );
  }
}
