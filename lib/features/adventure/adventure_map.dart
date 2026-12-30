// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import 'adventure_levels.dart';

class AdventureMapPage extends StatefulWidget {
  const AdventureMapPage({
    super.key,
    required this.unlockedLevel,
    required this.completedLevels,
    required this.adventureRewards,
    required this.onBack,
    required this.onSettings,
    required this.onPlayLevel,
  });

  final int unlockedLevel;
  final Set<int> completedLevels;
  final int adventureRewards;
  final VoidCallback onBack;
  final VoidCallback onSettings;
  final ValueChanged<int> onPlayLevel;

  @override
  State<AdventureMapPage> createState() => _AdventureMapPageState();
}

class _AdventureMapPageState extends State<AdventureMapPage> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToCurrent());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _jumpToCurrent() {
    if (!_scroll.hasClients) return;
    final indexFromBottom =
        (widget.unlockedLevel - 1).clamp(0, adventureLevelCount - 1);
    final offset = (indexFromBottom * 108.0) - 80;
    _scroll.jumpTo(offset.clamp(0.0, _scroll.position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('adventure-map'),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4DA3FF), Color(0xFF2F7BFF), Color(0xFF1B4F9C)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 12, 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white),
                    ),
                    const Expanded(
                      child: Text(
                        'Adventure Mode',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .22),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.diamond_rounded,
                              color: Color(0xFFFF8AD4), size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${widget.adventureRewards}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Audio settings',
                      onPressed: widget.onSettings,
                      icon: const Icon(Icons.settings_outlined,
                          color: Colors.white),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    const Positioned.fill(
                        child: CustomPaint(painter: _AdventureLandPainter())),
                    ListView.builder(
                      controller: _scroll,
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(12, 18, 12, 18),
                      itemCount: adventureLevelCount,
                      itemBuilder: (context, index) {
                        final number = index + 1;
                        return _LevelPathRow(
                          number: number,
                          unlockedLevel: widget.unlockedLevel,
                          completed: widget.completedLevels.contains(number),
                          onPlay: () => widget.onPlayLevel(number),
                        );
                      },
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF163E86),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Complete levels to unlock amazing rewards!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelPathRow extends StatelessWidget {
  const _LevelPathRow({
    required this.number,
    required this.unlockedLevel,
    required this.completed,
    required this.onPlay,
  });

  final int number;
  final int unlockedLevel;
  final bool completed;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final locked = number > unlockedLevel;
    final current = number == unlockedLevel;
    final alignLeft = number.isOdd;
    final node = _LevelNode(
      number: number,
      locked: locked,
      completed: completed,
      current: current,
      onPlay: locked ? null : onPlay,
    );
    final chest = number % 5 == 0
        ? _RewardChest(unlocked: number <= unlockedLevel)
        : const SizedBox(width: 54, height: 54);

    return SizedBox(
      height: 108,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _PathConnectorPainter(leftToRight: alignLeft),
            ),
          ),
          Align(
            alignment: alignLeft ? Alignment.centerLeft : Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: node,
            ),
          ),
          if (number % 5 == 0)
            Align(
              alignment:
                  alignLeft ? Alignment.centerRight : Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: chest,
              ),
            ),
        ],
      ),
    );
  }
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.number,
    required this.locked,
    required this.completed,
    required this.current,
    required this.onPlay,
  });

  final int number;
  final bool locked;
  final bool completed;
  final bool current;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final colors = locked
        ? const [Color(0xFFB7C0CC), Color(0xFF8B95A3)]
        : current
            ? const [Color(0xFFFFC14D), Color(0xFFFF8A1F)]
            : const [Color(0xFF6EC8FF), Color(0xFF2F7BFF)];
    return GestureDetector(
      onTap: onPlay,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: current ? 74 : 64,
            height: current ? 74 : 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: colors,
              ),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: (current ? const Color(0xFFFF9A2E) : Colors.black)
                      .withValues(alpha: .35),
                  blurRadius: current ? 16 : 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (locked)
                        const Icon(Icons.lock_rounded,
                            color: Colors.white, size: 14),
                      Text(
                        '$number',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: locked ? 16 : 24,
                        ),
                      ),
                      if (locked)
                        const Text('LOCKED',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 7,
                                fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var star = 0; star < 3; star++)
                Icon(
                  Icons.star_rounded,
                  size: 14,
                  color: completed
                      ? const Color(0xFFFFD45F)
                      : Colors.white.withValues(alpha: locked ? .2 : .45),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RewardChest extends StatelessWidget {
  const _RewardChest({required this.unlocked});
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: unlocked ? 1 : .55,
      child: Container(
        width: 54,
        height: 46,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: const LinearGradient(
            colors: [Color(0xFFFFD56A), Color(0xFFE0A126)],
          ),
          border: Border.all(color: const Color(0xFF8A5A10), width: 2),
        ),
        child: Icon(
          unlocked ? Icons.inventory_2_rounded : Icons.lock_rounded,
          color: const Color(0xFF6A3E08),
        ),
      ),
    );
  }
}

class _PathConnectorPainter extends CustomPainter {
  const _PathConnectorPainter({required this.leftToRight});
  final bool leftToRight;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE8C98A)
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path();
    final startX = leftToRight ? size.width * .22 : size.width * .78;
    final endX = leftToRight ? size.width * .78 : size.width * .22;
    path.moveTo(startX, size.height);
    path.quadraticBezierTo(size.width * .5, size.height * .45, endX, 0);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PathConnectorPainter oldDelegate) =>
      oldDelegate.leftToRight != leftToRight;
}

class _AdventureLandPainter extends CustomPainter {
  const _AdventureLandPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7EC8FF), Color(0xFF3D8C4A), Color(0xFF1F6A38)],
        ).createShader(Offset.zero & size),
    );
    final hill = Paint()..color = const Color(0xFF4EAE57);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .2, size.height * .35),
        width: size.width * .7,
        height: size.height * .28,
      ),
      hill,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .82, size.height * .62),
        width: size.width * .62,
        height: size.height * .3,
      ),
      Paint()..color = const Color(0xFF3E9A4C),
    );
    canvas.drawCircle(
      Offset(size.width * .18, size.height * .22),
      28,
      Paint()..color = const Color(0xFF2E7D3A),
    );
    canvas.drawCircle(
      Offset(size.width * .78, size.height * .48),
      34,
      Paint()..color = const Color(0xFF2E7D3A),
    );
  }

  @override
  bool shouldRepaint(covariant _AdventureLandPainter oldDelegate) => false;
}

class SadBlockMascot extends StatelessWidget {
  const SadBlockMascot({super.key, this.size = 108});
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _SadBlockPainter(),
    );
  }
}

class _SadBlockPainter extends CustomPainter {
  const _SadBlockPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.width * .22),
    );
    canvas.drawRRect(
      rect.shift(const Offset(0, 6)),
      Paint()..color = const Color(0xFF3A2A78),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8ED0FF), Color(0xFF4B7BFF), Color(0xFF3A4ED0)],
        ).createShader(Offset.zero & size),
    );
    final eye = Paint()..color = const Color(0xFF1B2458);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .34, size.height * .42),
        width: size.width * .12,
        height: size.height * .16,
      ),
      eye,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * .66, size.height * .42),
        width: size.width * .12,
        height: size.height * .16,
      ),
      eye,
    );
    final mouth = Path()
      ..moveTo(size.width * .34, size.height * .70)
      ..quadraticBezierTo(
        size.width * .50,
        size.height * .58,
        size.width * .66,
        size.height * .70,
      );
    canvas.drawPath(
      mouth,
      Paint()
        ..color = const Color(0xFF1B2458)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SadBlockPainter oldDelegate) => false;
}
