// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Classic Apple Music / Spotify Minimalist Brand Intro

import 'dart:ui';
import 'package:flutter/material.dart';
import 'aura_equalizer.dart';

class AuraSplashScreen extends StatefulWidget {
  final VoidCallback onFinish;

  const AuraSplashScreen({super.key, required this.onFinish});

  @override
  State<AuraSplashScreen> createState() => _AuraSplashScreenState();
}

class _AuraSplashScreenState extends State<AuraSplashScreen> with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _exitController;

  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;
  late final Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();

    // Subtle ambient breathing glow
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Classic subtle dissolve exit (minimalist Apple Music / Spotify style)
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

    // Start graceful dissolve after calm intro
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
                    width: 200 * _glowAnimation.value,
                    height: 200 * _glowAnimation.value,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF06B6D4).withOpacity(0.22),
                          const Color(0xFF3B82F6).withOpacity(0.08),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),

                // Classic Minimal Emblem & Brand Name
                Center(
                  child: Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF06B6D4).withOpacity(0.3 * _glowAnimation.value),
                                blurRadius: 20,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            'assets/app_icon.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: const Color(0xFF06B6D4),
                              child: const Icon(Icons.music_note_rounded, size: 36, color: Colors.white),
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
