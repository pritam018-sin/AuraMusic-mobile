// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Animated Mini Sound Wave Equalizer Widget

import 'package:flutter/material.dart';

class AuraEqualizerBars extends StatefulWidget {
  final bool isPlaying;
  final Color color;
  final double size;
  final int barCount;

  const AuraEqualizerBars({
    super.key,
    this.isPlaying = true,
    this.color = const Color(0xFF06B6D4),
    this.size = 18,
    this.barCount = 3,
  });

  @override
  State<AuraEqualizerBars> createState() => _AuraEqualizerBarsState();
}

class _AuraEqualizerBarsState extends State<AuraEqualizerBars> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.isPlaying) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant AuraEqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        if (!_controller.isAnimating) {
          _controller.repeat(reverse: true);
        }
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final barWidth = (widget.size / (widget.barCount * 1.8)).clamp(2.0, 4.0);
    final spacing = (widget.size / (widget.barCount * 3.5)).clamp(1.5, 3.0);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(widget.barCount, (i) {
              double factor;
              if (widget.isPlaying) {
                // Different phase per bar for realistic audio equalizer look
                final phase = (i * 0.35) % 1.0;
                final val = (_controller.value + phase) % 1.0;
                factor = 0.25 + 0.75 * (val < 0.5 ? val * 2 : (1.0 - val) * 2);
              } else {
                factor = (i == 1) ? 0.6 : 0.35;
              }

              return Container(
                margin: EdgeInsets.symmetric(horizontal: spacing / 2),
                width: barWidth,
                height: (widget.size * factor).clamp(3.0, widget.size),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(barWidth / 2),
                  boxShadow: widget.isPlaying
                      ? [
                          BoxShadow(
                            color: widget.color.withOpacity(0.55),
                            blurRadius: 4,
                            spreadRadius: 0.5,
                          ),
                        ]
                      : null,
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
