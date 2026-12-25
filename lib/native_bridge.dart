import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _ch = MethodChannel('arch.qris/native');
  static const EventChannel _ev = EventChannel('arch.qris/events');

  static Future<bool> startService() async =>
      await _ch.invokeMethod<bool>('startService') ?? false;

  static Future<bool> showOverlay() async =>
      await _ch.invokeMethod<bool>('showOverlay') ?? false;

  static Future<bool> hideOverlay() async =>
      await _ch.invokeMethod<bool>('hideOverlay') ?? false;

  static Future<bool> lockNow() async =>
      await _ch.invokeMethod<bool>('lockNow') ?? false;

  static Future<bool> isAdmin() async =>
      await _ch.invokeMethod<bool>('isAdmin') ?? false;

  static Future<bool> isAccessibilityEnabled() async =>
      await _ch.invokeMethod<bool>('isAccessibilityEnabled') ?? false;

  static Future<void> openAccessibilitySettings() async {
    await _ch.invokeMethod('openAccessibilitySettings');
  }

  static Future<void> openOverlaySettings() async {
    await _ch.invokeMethod('openOverlaySettings');
  }

  static Future<void> openAdminSettings() async {
    await _ch.invokeMethod('openAdminSettings');
  }

  static Future<bool> tap(double x, double y) async =>
      await _ch.invokeMethod<bool>('tap', {'x': x, 'y': y}) ?? false;

  static Future<bool> click(String text) async =>
      await _ch.invokeMethod<bool>('click', {'text': text}) ?? false;

  static Future<bool> clickId(String id) async =>
      await _ch.invokeMethod<bool>('clickId', {'id': id}) ?? false;

  static Future<bool> setText(String id, String value) async =>
      await _ch.invokeMethod<bool>('setText', {'id': id, 'value': value}) ?? false;

  static Future<String> dumpScreen() async =>
      await _ch.invokeMethod<String>('dumpScreen') ?? 'off';

  static Future<String> foregroundPackage() async =>
      await _ch.invokeMethod<String>('foregroundPackage') ?? '';

  static Future<bool> openPackage(String pkg) async =>
      await _ch.invokeMethod<bool>('openPackage', {'pkg': pkg}) ?? false;

  static Stream<Map<String, dynamic>> get events {
    return _ev.receiveBroadcastStream().map((e) {
      return Map<String, dynamic>.from(e as Map);
    });
  }
}