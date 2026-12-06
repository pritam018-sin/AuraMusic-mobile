// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Animated Concept-B Mobius Wave Outline Builder Loader

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

/// Sleek animated Mobius ribbon outline-tracing loader for AuraMusic.
/// Progressively builds and sweeps the Concept-B tilted Mobius glass
/// silhouette in neon electric cyan -> sky blue -> aurora violet.
class AuraLoader extends StatefulWidget {
  final double size;
  final String? label;
  final bool showHalo;
  final bool onLightSurface;
  final Duration duration;

  const AuraLoader({
    super.key,
    this.size = 48,
    this.label,
    this.showHalo = true,
    this.onLightSurface = false,
    this.duration = const Duration(milliseconds: 2200),
  });

  @override
  State<AuraLoader> createState() => _AuraLoaderState();
}

class _AuraLoaderState extends State<AuraLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loaderGraphic = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _MobiusOutlinePainter(
              progress: _controller.value,
              showHalo: widget.showHalo,
              onLightSurface: widget.onLightSurface,
            ),
          ),
        );
      },
    );

    if (widget.label == null) {
      return loaderGraphic;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        loaderGraphic,
        const SizedBox(height: 14),
        Text(
          widget.label!,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.72),
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

class _MobiusOutlinePainter extends CustomPainter {
  final double progress;
  final bool showHalo;
  final bool onLightSurface;

  static Path? _cachedUnitPath;

  _MobiusOutlinePainter({
    required this.progress,
    required this.showHalo,
    required this.onLightSurface,
  });

  /// Builds a normalized [-1..1] continuous 1-twist Mobius strip boundary path.
  /// Traversing t in [0, 4*pi] draws both twisted ribbon rails seamlessly
  /// tilted diagonally (-24 deg) to mirror Concept B's sculptural silhouette.
  static Path _getUnitMobiusPath() {
    if (_cachedUnitPath != null) return _cachedUnitPath!;

    const int steps = 280;
    const double tilt = -0.42; // ~ -24 deg diagonal posture
    const double a = 1.0;
    const double b = 0.62;
    const double ribbonHalfW = 0.185;
    final cosR = math.cos(tilt);
    final sinR = math.sin(tilt);

    final path = Path();
    for (int i = 0; i <= steps; i++) {
      final t = (4.0 * math.pi * i) / steps;
      final cx = a * math.cos(t);
      final cy = b * math.sin(2.0 * t);

      final dx = -a * math.sin(t);
      final dy = 2.0 * b * math.cos(2.0 * t);
      final mag = math.sqrt(dx * dx + dy * dy) + 1e-9;
      final nx = -dy / mag;
      final ny = dx / mag;

      final offset = ribbonHalfW * math.cos(t * 0.5);
      final px = cx + offset * nx;
      final py = cy + offset * ny;

      final rx = px * cosR - py * sinR;
      final ry = px * sinR + py * cosR;

      if (i == 0) {
        path.moveTo(rx, ry);
      } else {
        path.lineTo(rx, ry);
      }
    }
    path.close();
    _cachedUnitPath = path;
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final scale = side * 0.36;
    final center = Offset(size.width / 2, size.height / 2);

    // Transform unit path to canvas dimensions
    final matrix = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0.0, 1.0)
      ..scaleByDouble(scale, scale, 1.0, 1.0);
    final path = _getUnitMobiusPath().transform(matrix.storage);

    final strokeW = (side * 0.055).clamp(1.6, 3.8);
    final rect = Offset.zero & size;

    // 1. Ambient breathing halo behind the Mobius outline
    if (showHalo && !onLightSurface && side >= 28) {
      final pulse = 0.5 + 0.5 * math.sin(progress * 2 * math.pi);
      final haloPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF00E5FF).withValues(alpha: 0.14 + 0.10 * pulse),
            const Color(0xFFA855F7).withValues(alpha: 0.08 + 0.06 * pulse),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: side * 0.62));
      canvas.drawCircle(center, side * 0.62, haloPaint);
    }

    // 2. Subtle frosted glass silhouette base track
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW * 0.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = onLightSurface
          ? Colors.black.withValues(alpha: 0.14)
          : Colors.white.withValues(alpha: 0.11);
    canvas.drawPath(path, trackPaint);

    // 3. Extract progressive animated outline-building segment
    // Phase 0.00..0.58: Outline progressively builds from 0% to 100%
    // Phase 0.58..0.70: Full outline briefly holds & glows
    // Phase 0.70..1.00: Tail smoothly sweeps forward from 0% to 100%
    double startFrac;
    double endFrac;
    if (progress <= 0.58) {
      final t = Curves.easeInOutCubic.transform(progress / 0.58);
      startFrac = 0.0;
      endFrac = t;
    } else if (progress <= 0.70) {
      startFrac = 0.0;
      endFrac = 1.0;
    } else {
      final t = Curves.easeInOutCubic.transform((progress - 0.70) / 0.30);
      startFrac = t;
      endFrac = 1.0;
    }

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final totalLen = metric.length;
    if (totalLen <= 0) return;

    final startLen = (startFrac * totalLen).clamp(0.0, totalLen);
    final endLen = (endFrac * totalLen).clamp(0.0, totalLen);
    if (endLen <= startLen) return;

    final activePath = metric.extractPath(startLen, endLen);

    // Fixed spatial gradient matching Concept B (Cyan bottom-left -> Violet top-right)
    final gradientShader = LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: onLightSurface
          ? const [
              Color(0xFF0284C7),
              Color(0xFF4F46E5),
              Color(0xFF7C3AED),
            ]
          : const [
              Color(0xFF00E5FF),
              Color(0xFF38BDF8),
              Color(0xFFA855F7),
            ],
    ).createShader(rect);

    // Outer neon bloom for dark surfaces
    if (!onLightSurface) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = gradientShader
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, strokeW * 1.4);
      canvas.drawPath(activePath, glowPaint);
    }

    // Precision foreground vector stroke
    final activePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = gradientShader;
    canvas.drawPath(activePath, activePaint);

    // Luminous leading spark at the tip while outline is building
    if (progress <= 0.65 && !onLightSurface) {
      final tangent = metric.getTangentForOffset(endLen);
      if (tangent != null) {
        final tipGlow = Paint()
          ..color = const Color(0xFF67E8F9).withValues(alpha: 0.75)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, strokeW * 1.6);
        canvas.drawCircle(tangent.position, strokeW * 1.35, tipGlow);
        canvas.drawCircle(
          tangent.position,
          strokeW * 0.7,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MobiusOutlinePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.showHalo != showHalo ||
        oldDelegate.onLightSurface != onLightSurface;
  }
}
