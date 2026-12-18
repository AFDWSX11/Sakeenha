import 'dart:io' show Platform;
import 'package:flutter/services.dart';

class ShieldChannel {
  static const _channel = MethodChannel('com.sakeenah.app/shield');

  static bool get supportsBackgroundOverlay => Platform.isAndroid;

  static Future<bool> hasOverlayPermission() async {
    if (!supportsBackgroundOverlay) return false;
    return await _channel.invokeMethod<bool>('hasOverlayPermission') ?? false;
  }

  static Future<void> requestOverlayPermission() async {
    if (!supportsBackgroundOverlay) return;
    await _channel.invokeMethod('requestOverlayPermission');
  }

  static Future<void> startShield({double blurStrength = 20.0}) async {
    if (!supportsBackgroundOverlay) return;
    await _channel.invokeMethod('startShield', {'blurStrength': blurStrength});
  }

  static Future<void> stopShield() async {
    if (!supportsBackgroundOverlay) return;
    await _channel.invokeMethod('stopShield');
  }

  static Future<void> toggleOverlay(bool visible) async {
    if (!supportsBackgroundOverlay) return;
    await _channel.invokeMethod('toggleOverlay', {'visible': visible});
  }
}
