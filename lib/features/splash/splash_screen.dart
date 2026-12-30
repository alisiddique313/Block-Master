// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/block_theme.dart';
import '../../widgets/block_master_logo.dart';
import '../../widgets/candy_block.dart';
import '../gameplay/game_screen.dart';

const splashDuration = Duration(milliseconds: 2400);

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: splashDuration,
  );

  late final Animation<double> _title = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, .28, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _gather = CurvedAnimation(
    parent: _controller,
    curve: const Interval(.12, .74, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _settle = CurvedAnimation(
    parent: _controller,
    curve: const Interval(.68, .92, curve: Curves.easeOutBack),
  );

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onFinished();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('splash-screen'),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF5B6FE0),
              Color(0xFF3D4C9A),
              Color(0xFF243066),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return SizedBox.expand(
                  child: Column(
                    children: [
                      Opacity(
                        opacity: _title.value,
                        child: Transform.translate(
                          offset: Offset(0, (1 - _title.value) * -22),
                          child: Transform.scale(
                            scale: .92 + _title.value * .08,
                            child: const BlockMasterSplashTitle(fontSize: 36),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: _AssemblingLogo(
                              gather: _gather.value,
                              settle: _settle.value.clamp(0, 1),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _AssemblingLogo extends StatelessWidget {
  const _AssemblingLogo({
    required this.gather,
    required this.settle,
  });

  final double gather;
  final double settle;

  static const _cell = 78.0;
  static const _gap = 8.0;
  static const _stage = 320.0;

  static const _pieces = [
    _SplashPiece(
      colorIndex: 5,
      scatter: Offset(-108, -118),
      spin: -0.55,
    ),
    _SplashPiece(
      colorIndex: 0,
      scatter: Offset(112, -102),
      spin: 0.48,
    ),
    _SplashPiece(
      colorIndex: 2,
      scatter: Offset(-114, 112),
      spin: 0.42,
    ),
    _SplashPiece(
      colorIndex: 3,
      scatter: Offset(106, 120),
      spin: -0.38,
    ),
  ];

  Offset _homeFor(int index) {
    final col = index % 2;
    final row = index ~/ 2;
    final stride = _cell + _gap;
    return Offset(
      (col - .5) * stride,
      (row - .5) * stride,
    );
  }

  @override
  Widget build(BuildContext context) {
    final plateSize = _cell * 2 + _gap + 22;
    return SizedBox(
      width: _stage,
      height: _stage + 36,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: settle,
            child: Transform.scale(
              scale: .86 + settle * .14,
              child: Container(
                width: plateSize,
                height: plateSize,
                decoration: BoxDecoration(
                  color: navyDeep,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .16),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
              ),
            ),
          ),
          for (var i = 0; i < _pieces.length; i++) _flyingBlock(i, _pieces[i]),
          Positioned(
            top: 18,
            child: Opacity(
              opacity: settle,
              child: Transform.translate(
                offset: Offset(0, (1 - settle) * -16),
                child: const _LogoCrown(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _flyingBlock(int index, _SplashPiece piece) {
    final home = _homeFor(index);
    final offset = Offset.lerp(piece.scatter, home, gather)!;
    return Transform.translate(
      offset: offset,
      child: Transform.rotate(
        angle: piece.spin * (1 - gather),
        child: Transform.scale(
          scale: .78 + gather * .22,
          child: CandyBlock(
            key: ValueKey('splash-block-$index'),
            color: palette[piece.colorIndex],
            size: _cell,
          ),
        ),
      ),
    );
  }
}

class _SplashPiece {
  const _SplashPiece({
    required this.colorIndex,
    required this.scatter,
    required this.spin,
  });

  final int colorIndex;
  final Offset scatter;
  final double spin;
}

class _LogoCrown extends StatelessWidget {
  const _LogoCrown();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CandyBlock(color: Color(0xFFF2C93A), size: 16),
        SizedBox(width: 5),
        CandyBlock(color: Color(0xFFFFD15A), size: 22),
        SizedBox(width: 5),
        CandyBlock(color: Color(0xFFF2C93A), size: 16),
      ],
    );
  }
}

class SplashGate extends StatefulWidget {
  const SplashGate({super.key});

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _ready = false;

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return SplashScreen(
        onFinished: () {
          if (mounted) setState(() => _ready = true);
        },
      );
    }
    return const GameScreen();
  }
}
