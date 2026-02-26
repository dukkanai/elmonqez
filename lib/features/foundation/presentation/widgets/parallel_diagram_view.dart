import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../diagram/parallel_diagram_spec.dart';

class ParallelDiagramView extends StatelessWidget {
  const ParallelDiagramView({super.key, required this.spec, this.altAr});

  final ParallelDiagramSpec spec;
  final String? altAr;

  @override
  Widget build(BuildContext context) {
    final ratio = spec.height == 0 ? 1.0 : spec.width / spec.height;

    return Semantics(
      label: altAr,
      child: AspectRatio(
        aspectRatio: ratio,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scaleX = constraints.maxWidth / spec.width;
            final scaleY = constraints.maxHeight / spec.height;
            return Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _ParallelPainter(
                    spec: spec,
                    scaleX: scaleX,
                    scaleY: scaleY,
                    textStyle: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                ..._buildLabels(context, scaleX, scaleY),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildLabels(BuildContext context, double sx, double sy) {
    final out = <Widget>[];
    for (final label in spec.textLabels) {
      out.add(
        Positioned(
          left: label.x * sx - 24,
          top: label.y * sy - 10,
          child: IgnorePointer(
            child: Text(
              label.textAr,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
              textDirection: TextDirection.rtl,
            ),
          ),
        ),
      );
    }
    return out;
  }
}

class _ParallelPainter extends CustomPainter {
  _ParallelPainter({
    required this.spec,
    required this.scaleX,
    required this.scaleY,
    required this.textStyle,
  });

  final ParallelDiagramSpec spec;
  final double scaleX;
  final double scaleY;
  final TextStyle? textStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final points = <String, Offset>{
      for (final p in spec.points) p.id: Offset(p.x * scaleX, p.y * scaleY),
    };

    final linePaint = Paint()
      ..color = const Color(0xFF111111)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final auxPaint = Paint()
      ..color = const Color(0xFF0F766E)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final dotPaint = Paint()
      ..color = const Color(0xFF111111)
      ..style = PaintingStyle.fill;

    for (final line in spec.lines) {
      final a = points[line.from];
      final b = points[line.to];
      if (a == null || b == null) continue;
      final paint = line.kind == 'transversal' ? auxPaint : linePaint;
      canvas.drawLine(a, b, paint);
    }

    for (final mark in spec.parallelMarks) {
      final a = points[mark.from];
      final b = points[mark.to];
      if (a == null || b == null) continue;
      final segments = _markSegments(a, b, mark.count);
      for (final s in segments) {
        canvas.drawLine(s.$1, s.$2, linePaint);
      }
    }

    for (final arc in spec.angleArcs) {
      final v = points[arc.vertex];
      final a = points[arc.from];
      final b = points[arc.to];
      if (v == null || a == null || b == null) continue;
      final start = _angleOf(v, a);
      final end = _angleOf(v, b);
      final radius = (arc.radius ?? 18.0) * ((scaleX + scaleY) / 2);
      final rect = Rect.fromCircle(center: v, radius: radius);
      canvas.drawArc(rect, start, _sweepAngle(start, end), false, auxPaint);

      final label = arc.labelAr;
      if (label != null && label.trim().isNotEmpty) {
        final mid = start + _sweepAngle(start, end) / 2;
        final anchor = Offset(
          v.dx + (radius + 12) * math.cos(mid),
          v.dy + (radius + 12) * math.sin(mid),
        );
        _drawText(canvas, label, anchor);
      }
    }

    for (final ra in spec.rightAngleMarks) {
      final v = points[ra.vertex];
      final a = points[ra.a];
      final b = points[ra.b];
      if (v == null || a == null || b == null) continue;
      final d = (ra.size ?? 8) * ((scaleX + scaleY) / 2);
      final p1 = Offset(
        v.dx + d * math.cos(_angleOf(v, a)),
        v.dy + d * math.sin(_angleOf(v, a)),
      );
      final p2 = Offset(
        v.dx + d * math.cos(_angleOf(v, b)),
        v.dy + d * math.sin(_angleOf(v, b)),
      );
      final pCorner = Offset(p1.dx + (p2.dx - v.dx), p1.dy + (p2.dy - v.dy));
      final path = Path()
        ..moveTo(v.dx, v.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(pCorner.dx, pCorner.dy)
        ..lineTo(p2.dx, p2.dy);
      canvas.drawPath(path, auxPaint);
    }

    for (final point in spec.points) {
      final p = points[point.id];
      if (p == null) continue;
      canvas.drawCircle(p, 3.2, dotPaint);
      final label = point.labelAr;
      if (label != null && label.trim().isNotEmpty) {
        _drawText(canvas, label, Offset(p.dx + 10, p.dy - 10));
      }
    }
  }

  double _angleOf(Offset from, Offset to) {
    return math.atan2(to.dy - from.dy, to.dx - from.dx);
  }

  double _sweepAngle(double start, double end) {
    var s = start;
    var e = end;
    while (e < s) {
      e += math.pi * 2;
    }
    var delta = e - s;
    if (delta > math.pi) {
      final temp = s;
      s = e;
      e = temp + math.pi * 2;
      delta = e - s;
    }
    return delta;
  }

  List<(Offset, Offset)> _markSegments(Offset a, Offset b, int count) {
    final mx = (a.dx + b.dx) / 2;
    final my = (a.dy + b.dy) / 2;
    final angle = _angleOf(a, b) + math.pi / 2;
    const len = 6.0;
    const gap = 6.0;
    final out = <(Offset, Offset)>[];
    final total = count.clamp(1, 2);
    for (var i = 0; i < total; i++) {
      final shift = total == 1 ? 0.0 : (i == 0 ? -gap / 2 : gap / 2);
      final cx = mx + shift * math.cos(angle - math.pi / 2);
      final cy = my + shift * math.sin(angle - math.pi / 2);
      out.add((
        Offset(cx - len * math.cos(angle), cy - len * math.sin(angle)),
        Offset(cx + len * math.cos(angle), cy + len * math.sin(angle)),
      ));
    }
    return out;
  }

  void _drawText(Canvas canvas, String text, Offset anchor) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style:
            textStyle?.copyWith(
              fontSize: (textStyle?.fontSize ?? 12),
              fontWeight: FontWeight.w700,
              color: const Color(0xFF111111),
            ) ??
            const TextStyle(
              color: Color(0xFF111111),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    painter.paint(
      canvas,
      Offset(anchor.dx - painter.width / 2, anchor.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _ParallelPainter oldDelegate) {
    return oldDelegate.spec != spec ||
        oldDelegate.scaleX != scaleX ||
        oldDelegate.scaleY != scaleY;
  }
}
