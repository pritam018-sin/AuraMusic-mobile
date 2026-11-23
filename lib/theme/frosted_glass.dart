// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Frosted Glass Container

import 'dart:ui';
import 'package:flutter/material.dart';

class FrostedGlass extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Border? border;

  const FrostedGlass({
    super.key,
    required this.child,
    this.blur = 20.0,
    this.opacity = 0.65,
    this.borderRadius,
    this.padding,
    this.color,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final br = borderRadius ?? BorderRadius.circular(16);
    return ClipRRect(
      borderRadius: br,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: color ?? const Color(0xFF141722).withOpacity(opacity),
            borderRadius: br,
            border: border ??
                Border.all(
                  color: Colors.white.withOpacity(0.08),
                  width: 1.0,
                ),
          ),
          child: child,
        ),
      ),
    );
  }
}
