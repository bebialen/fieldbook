import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../visits/visit.dart';
import 'theme.dart';

class SummaryCard extends StatelessWidget {
  const SummaryCard(this.journal, {super.key});
  final Journal journal;

  @override
  Widget build(BuildContext context) {
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 18 ||
        MediaQuery.sizeOf(context).width < 340;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: ColoredBox(
        color: forest,
        child: CustomPaint(
          painter: _Contours(showRoute: !large && journal.visits.length < 1000),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TOTAL VISITS',
                  style: TextStyle(
                    color: sage,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${journal.visits.length}',
                  style: const TextStyle(
                    fontSize: 52,
                    height: 1.06,
                    color: paper,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -1.6,
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: Color(0x38FFFFFF)),
                const SizedBox(height: 14),
                Flex(
                  direction: large ? Axis.vertical : Axis.horizontal,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _stat(
                      Icons.check_circle_outline_rounded,
                      sage,
                      '${journal.synced} synced',
                      large,
                    ),
                    SizedBox(height: large ? 8 : 0, width: large ? 0 : 12),
                    _stat(
                      Icons.schedule_rounded,
                      const Color(0xFFFFCD8D),
                      '${journal.waiting} waiting',
                      large,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stat(IconData icon, Color color, String label, bool stacked) {
    final row = Row(
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              color: paper,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
    return stacked ? row : Expanded(child: row);
  }
}

class _Contours extends CustomPainter {
  const _Contours({required this.showRoute});
  final bool showRoute;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader =
          const LinearGradient(
            colors: [Colors.transparent, Color(0x45D8E9B8)],
          ).createShader(
            Rect.fromLTWH(size.width * .25, 0, size.width * .7, size.height),
          );
    final center = Offset(size.width - 68, 36);
    for (double r = 12; r < 220; r += 9) {
      final loop = Path();
      for (var i = 0; i <= 120; i++) {
        final t = math.pi * i / 60;
        final radius =
            r * (1 + .12 * math.sin(3 * t + r * .012) + .075 * math.sin(5 * t));
        final p =
            center +
            Offset(
              radius * math.cos(t) * 1.24 + radius * math.sin(t) * .32,
              radius * math.sin(t) * .77,
            );
        if (i == 0) {
          loop.moveTo(p.dx, p.dy);
        } else {
          loop.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(loop, paint);
    }
    if (!showRoute) return;
    final route = Path()
      ..moveTo(size.width - 151, 87)
      ..cubicTo(
        size.width - 133,
        39,
        size.width - 101,
        115,
        size.width - 67,
        57,
      );
    paint
      ..shader = null
      ..color = sage
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final metric = route.computeMetrics().first;
    for (double i = 0; i < metric.length; i += 7) {
      canvas.drawPath(metric.extractPath(i, i + 2), paint);
    }
    canvas.drawCircle(Offset(size.width - 151, 87), 3.5, paint);
    final pin = Path()
      ..moveTo(0, 14)
      ..cubicTo(-4, 10, -12, 2, -12, -5)
      ..arcToPoint(const Offset(12, -5), radius: const Radius.circular(12))
      ..cubicTo(12, 2, 4, 10, 0, 14);
    paint.style = PaintingStyle.fill;
    canvas.drawPath(pin.shift(Offset(size.width - 66, 40)), paint);
    canvas.drawCircle(Offset(size.width - 66, 35), 4.5, paint..color = forest);
  }

  @override
  bool shouldRepaint(_Contours oldDelegate) =>
      oldDelegate.showRoute != showRoute;
}
