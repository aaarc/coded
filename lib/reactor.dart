import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'beacon.dart';
import 'interface.dart';

class Reactor extends StatelessWidget {
  const Reactor({
    super.key,
    required this.days,
    required this.unit,
    required this.progress,
    required this.milestone,
    required this.catchingUp,
    required this.message,
    required this.celebrating,
  });
  final int days;
  final String unit;
  final Animation<double> progress;
  final bool milestone;
  final bool catchingUp;
  final bool celebrating;
  final String message;

  @override
  Widget build(BuildContext context) {
    final accent = units[unit]!.color;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: ColoredBox(
        color: ink,
        child: Column(
          children: [
            SizedBox(
              height: 206,
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _Scope(accent))),
                  Positioned.fill(
                    child: Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 22),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('STREAK', style: label(lime)),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '$days',
                                    style: const TextStyle(
                                      fontSize: 77,
                                      height: 1.08,
                                      color: paper,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -4,
                                    ),
                                  ),
                                ),
                                Text(
                                  days == 1 ? 'day' : 'days',
                                  style: const TextStyle(
                                    color: paper,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 7,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: AnimatedBuilder(
                              animation: progress,
                              builder: (context, _) {
                                return Opacity(
                                  opacity: catchingUp && !celebrating
                                      ? 0.55
                                      : 1,
                                  child: RewardArt(
                                    unit: unit,
                                    progress: progress.value,
                                    milestone: milestone,
                                    days: days,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              color: const Color(0xff302940),
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
              child: Row(
                children: [
                  Icon(
                    celebrating ? Icons.check_circle : Icons.bolt,
                    color: lime,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        style: const TextStyle(
                          color: paper,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RewardArt extends StatelessWidget {
  const RewardArt({
    super.key,
    required this.unit,
    required this.progress,
    this.milestone = false,
    this.days = 0,
  });
  final String unit;
  final double progress;
  final bool milestone;
  final int days;

  @override
  Widget build(BuildContext context) {
    final intensity = milestone ? 1.0 : math.min(0.55, 0.16 + days / 100);
    return Stack(
      alignment: Alignment.center,
      fit: StackFit.expand,
      children: [
        if (progress > 0 && progress < 1)
          CustomPaint(painter: _Burst(progress, intensity, units[unit]!.color)),
        Beacon(unit: unit, progress: progress),
      ],
    );
  }
}

class _Scope extends CustomPainter {
  const _Scope(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.08);
    for (double x = 8; x < size.width; x += 12) {
      for (double y = 8; y < size.height; y += 12) {
        canvas.drawRect(Rect.fromLTWH(x, y, 1, 1), p);
      }
    }
    final center = Offset(size.width * 0.71, size.height * 0.50);
    p
      ..style = PaintingStyle.stroke
      ..color = color.withValues(alpha: 0.17);
    for (final radius in [65.0, 77.0]) {
      canvas.drawCircle(center, radius, p);
    }
    for (var i = 0; i < 24; i++) {
      final v = Offset(math.cos(i * math.pi / 12), math.sin(i * math.pi / 12));
      canvas.drawLine(center + v * 77, center + v * (i % 6 == 0 ? 88 : 80), p);
    }
  }

  @override
  bool shouldRepaint(_Scope old) => old.color != color;
}

class _Burst extends CustomPainter {
  _Burst(this.p, this.intensity, this.color);
  final double p, intensity;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * (0.24 + p * 0.28);
    final paint = Paint()
      ..color = color.withValues(alpha: math.sin(math.pi * p) * 0.8);
    for (var i = 0; i < 6 + (intensity * 12).round(); i++) {
      final a = i * 2.4;
      final point = c + Offset(math.cos(a), math.sin(a)) * r;
      canvas.drawRect(
        Rect.fromCenter(center: point, width: 3, height: i.isEven ? 3 : 6),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Burst old) =>
      old.p != p || old.color != color || old.intensity != intensity;
}
