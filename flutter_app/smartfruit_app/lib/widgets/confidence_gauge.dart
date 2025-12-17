import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../theme/app_theme.dart';

class ConfidenceGauge extends StatelessWidget {
  final double confidence;
  final double size;
  final Color? color;
  final bool showLabel;

  const ConfidenceGauge({
    super.key,
    required this.confidence,
    this.size = 120,
    this.color,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = (confidence * 100).clamp(0.0, 100.0);
    final gaugeColor = color ?? AppTheme.primaryGreen;
    
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background circle
          CustomPaint(
            size: Size(size, size),
            painter: _GaugePainter(
              progress: 1.0,
              color: Colors.grey[200]!,
              strokeWidth: 12,
            ),
          ),
          // Progress circle
          CustomPaint(
            size: Size(size, size),
            painter: _GaugePainter(
              progress: confidence,
              color: gaugeColor,
              strokeWidth: 12,
            ),
          ),
          // Percentage text
          if (showLabel)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${percentage.toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: size * 0.2,
                    fontWeight: FontWeight.bold,
                    color: gaugeColor,
                  ),
                ),
                Text(
                  'Confiance',
                  style: TextStyle(
                    fontSize: size * 0.1,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  _GaugePainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Draw arc from -90 degrees (top) to progress
    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

