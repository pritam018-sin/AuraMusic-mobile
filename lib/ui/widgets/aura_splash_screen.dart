// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Classic Apple Music / Spotify Minimalist Brand Intro

import 'package:flutter/material.dart';
import 'aura_equalizer.dart';

class AuraSplashScreen extends StatefulWidget {
  final VoidCallback onFinish;

  const AuraSplashScreen({super.key, required this.onFinish});

  @override
  State<AuraSplashScreen> createState() => _AuraSplashScreenState();
}

class _AuraSplashScreenState extends State<AuraSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _exitController;

  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;
  late final Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();

    // Subtle ambient breathing glow for app opening full 3D logo
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Classic subtle dissolve exit
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeOutCubic),
    );

    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInOut),
    );

    _exitController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onFinish();
      }
    });

    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) {
        _exitController.forward();
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseController, _exitController]),
      builder: (context, _) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Container(
            color: const Color(0xFF070709),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Soft Ambient Aura Vignette
                Center(
                  child: Container(
                    width: 220 * _glowAnimation.value,
                    height: 220 * _glowAnimation.value,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF00E5FF).withValues(alpha: 0.22),
                          const Color(0xFFA855F7).withValues(alpha: 0.10),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),

                // App Opening Emblem: Full Transparent 3D Mobius Logo & Brand Name
                Center(
                  child: Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.scale(
                          scale: 0.96 + 0.06 * (_glowAnimation.value - 0.92) / 0.16,
                          child: Image.asset(
                            'assets/app_icon.png',
                            width: 96,
                            height: 96,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.all_inclusive_rounded,
                              size: 64,
                              color: Color(0xFF00E5FF),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'AuraMusic',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.5,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const AuraEqualizerBars(
                          isPlaying: true,
                          size: 13,
                          color: Color(0xFF06B6D4),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
