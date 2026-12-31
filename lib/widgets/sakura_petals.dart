import 'dart:math' as math;

import 'package:flutter/material.dart';

class SakuraPetals extends StatefulWidget {
  final bool enabled;
  const SakuraPetals({super.key, required this.enabled});

  @override
  State<SakuraPetals> createState() => _SakuraPetalsState();
}

class _SakuraPetalsState extends State<SakuraPetals> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final List<_Petal> _petals = List.generate(14, _Petal.seeded);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 12));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant SakuraPetals oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final active = widget.enabled && !MediaQuery.disableAnimationsOf(context);
    if (active) {
      if (!_controller.isAnimating) _controller.repeat();
    } else if (_controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return RepaintBoundary(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _PetalPainter(_petals, _controller.value),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _Petal {
  final double x;
  final double speed;
  final double size;
  final double phase;
  final double sway;

  const _Petal(this.x, this.speed, this.size, this.phase, this.sway);

  factory _Petal.seeded(int index) {
    final rng = math.Random(index * 7919 + 17);
    return _Petal(
      rng.nextDouble(),
      0.45 + rng.nextDouble() * 0.65,
      6.0 + rng.nextDouble() * 5.0,
      rng.nextDouble(),
      14.0 + rng.nextDouble() * 18.0,
    );
  }
}

class _PetalPainter extends CustomPainter {
  static final Paint _petalPaint = Paint()
    ..color = const Color(0xFFF49BB2).withValues(alpha: 0.28)
    ..style = PaintingStyle.fill;

  final List<_Petal> petals;
  final double progress;

  _PetalPainter(this.petals, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in petals) {
      final t = (progress * p.speed + p.phase) % 1.0;
      final y = t * (size.height + 40) - 20;
      final x = p.x * size.width + math.sin(t * math.pi * 4 + p.phase * 6) * p.sway;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * math.pi * 2);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: p.size * 1.4, height: p.size * 0.85), _petalPaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _PetalPainter oldDelegate) => oldDelegate.progress != progress;
}
