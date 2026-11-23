// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - Apple Music Styled Minimal Top Dynamic Island Pill Toast Notification

import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';

class AuraToastData {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color iconColor;
  final Duration duration;

  AuraToastData({
    required this.title,
    this.subtitle,
    this.icon = Icons.info_outline_rounded,
    this.iconColor = const Color(0xFF06B6D4),
    this.duration = const Duration(milliseconds: 3000),
  });
}

class AuraToast {
  static final ValueNotifier<AuraToastData?> notifier = ValueNotifier(null);
  static Timer? _timer;

  static void show({
    required String title,
    String? subtitle,
    IconData icon = Icons.info_outline_rounded,
    Color iconColor = const Color(0xFF06B6D4),
    Duration duration = const Duration(milliseconds: 3000),
  }) {
    _timer?.cancel();
    notifier.value = AuraToastData(
      title: title,
      subtitle: subtitle,
      icon: icon,
      iconColor: iconColor,
      duration: duration,
    );
    _timer = Timer(duration, () {
      notifier.value = null;
    });
  }

  static void dismiss() {
    _timer?.cancel();
    notifier.value = null;
  }
}

class AuraToastView extends StatelessWidget {
  const AuraToastView({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuraToastData?>(
      valueListenable: AuraToast.notifier,
      builder: (context, toast, _) {
        if (toast == null) return const SizedBox.shrink();

        return SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 8, left: 16, right: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 420),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xF2151724),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white.withOpacity(0.14), width: 0.8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.45),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Accent Icon Pill
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: toast.iconColor.withOpacity(0.18),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(toast.icon, color: toast.iconColor, size: 16),
                        ),
                        const SizedBox(width: 10),

                        // Title & Subtitle
                        Flexible(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                toast.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              if (toast.subtitle != null && toast.subtitle!.isNotEmpty) ...[
                                const SizedBox(height: 1),
                                Text(
                                  toast.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: Colors.white.withOpacity(0.65),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(width: 8),

                        // Dismiss Cross Button
                        InkWell(
                          onTap: AuraToast.dismiss,
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: Colors.white.withOpacity(0.45),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
