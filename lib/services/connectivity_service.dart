// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic - High Performance Zero-Latency Network & Offline Connectivity Engine

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';

class ConnectivityService {
  static bool _isOffline = false;
  static bool get isOffline => _isOffline;

  static final ValueNotifier<bool> isOfflineNotifier = ValueNotifier<bool>(false);

  static Timer? _heartbeatTimer;
  static bool _isChecking = false;

  /// Initialize real-time network connectivity monitoring
  static Future<void> init() async {
    await checkConnection();

    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 12), (_) async {
      await checkConnection();
    });
  }

  /// Fast zero-overhead connection check (Direct IP socket probe, bypassing DNS hangs)
  static Future<bool> checkConnection() async {
    if (_isChecking) return !_isOffline;
    _isChecking = true;

    bool connected = false;
    try {
      // 1. Direct Socket Probe to Cloudflare / Google public DNS (instant <50ms response)
      final socket = await Socket.connect(
        '1.1.1.1',
        53,
        timeout: const Duration(milliseconds: 1200),
      );
      socket.destroy();
      connected = true;
    } catch (_) {
      try {
        final socket2 = await Socket.connect(
          '8.8.8.8',
          53,
          timeout: const Duration(milliseconds: 1200),
        );
        socket2.destroy();
        connected = true;
      } catch (_) {
        // 2. DNS lookup fallback
        try {
          final res = await InternetAddress.lookup('google.com')
              .timeout(const Duration(milliseconds: 1200));
          connected = res.isNotEmpty && res[0].rawAddress.isNotEmpty;
        } catch (_) {
          connected = false;
        }
      }
    }

    _isChecking = false;
    _setOfflineStatus(!connected);
    return connected;
  }

  /// Called whenever an API request succeeds
  static void reportSuccess() {
    _setOfflineStatus(false);
  }

  /// Called whenever an API request fails with SocketException or ClientException
  static void reportFailure() {
    _setOfflineStatus(true);
  }

  static void _setOfflineStatus(bool offline) {
    if (_isOffline != offline) {
      _isOffline = offline;
      isOfflineNotifier.value = offline;
      debugPrint('[ConnectivityService] Connection changed: ${_isOffline ? "OFFLINE" : "ONLINE"}');
    }
  }

  static void dispose() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }
}
