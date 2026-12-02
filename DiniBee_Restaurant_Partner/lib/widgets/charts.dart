import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class LineChart extends StatelessWidget {
  const LineChart({
    required this.values,
    this.color = AppColors.success,
    this.height = 150,
    this.labels = const [],
    this.highlightIndex,
    super.key,
  });

  final List<double> values;
  final Color color;
  final double height;
  final List<String> labels;
  final int? highlightIndex;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _LineChartPainter(values: values, color: color, labels: labels, highlightIndex: highlightIndex),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  const _LineChartPainter({required this.values, required this.color, required this.labels, this.highlightIndex});

  final List<double> values;
  final Color color;
  final List<String> labels;
  final int? highlightIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    const left = 8.0;
    const right = 8.0;
    const top = 12.0;
    final bottom = labels.isEmpty ? 10.0 : 26.0;
    final chartHeight = size.height - top - bottom;
    final chartWidth = size.width - left - right;
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final range = math.max(1, maxValue - minValue);

    final gridPaint = Paint()..color = AppColors.border.withValues(alpha: 0.85)..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = top + chartHeight * i / 3;
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), gridPaint);
    }

    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = left + chartWidth * i / (values.length - 1);
      final normalized = (values[i] - minValue) / range;
      final y = top + chartHeight * (1 - normalized * 0.84) - chartHeight * 0.04;
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final current = points[i];
      final midX = (previous.dx + current.dx) / 2;
      linePath.cubicTo(midX, previous.dy, midX, current.dy, current.dx, current.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, top + chartHeight)
      ..lineTo(points.first.dx, top + chartHeight)
      ..close();
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0.02)],
      ).createShader(Rect.fromLTWH(0, top, size.width, chartHeight));
    canvas.drawPath(fillPath, fillPaint);

    canvas.drawPath(
      linePath,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    for (var i = 0; i < points.length; i++) {
      if (i.isOdd && i != highlightIndex) continue;
      canvas.drawCircle(points[i], i == highlightIndex ? 4.5 : 3, Paint()..color = Colors.white);
      canvas.drawCircle(
        points[i],
        i == highlightIndex ? 4.5 : 3,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    if (labels.isNotEmpty) {
      final textPainter = TextPainter(textDirection: TextDirection.ltr, textAlign: TextAlign.center);
      for (var i = 0; i < labels.length; i++) {
        final x = left + chartWidth * i / math.max(1, labels.length - 1);
        textPainter.text = TextSpan(text: labels[i], style: const TextStyle(color: AppColors.muted, fontSize: 8));
        textPainter.layout(maxWidth: 44);
        textPainter.paint(canvas, Offset(x - textPainter.width / 2, size.height - 16));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) => oldDelegate.values != values || oldDelegate.color != color;
}

class DonutChart extends StatelessWidget {
  const DonutChart({required this.values, required this.colors, this.size = 112, this.centerText, super.key});

  final List<double> values;
  final List<Color> colors;
  final double size;
  final String? centerText;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _DonutPainter(values: values, colors: colors),
        child: Center(
          child: Text(
            centerText ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.ink, fontSize: 13, fontWeight: FontWeight.w700, height: 1.15),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.values, required this.colors});

  final List<double> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (sum, value) => sum + value);
    if (total <= 0) return;
    final rect = Rect.fromLTWH(5, 5, size.width - 10, size.height - 10);
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      canvas.drawArc(
        rect,
        start,
        sweep - 0.025,
        false,
        Paint()
          ..color = colors[i % colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 13
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => oldDelegate.values != values || oldDelegate.colors != colors;
}
