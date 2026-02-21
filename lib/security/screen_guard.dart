import 'dart:async';
import 'package:flutter/services.dart';

class ScreenGuard {
  static const MethodChannel _mc = MethodChannel('screen_guard/methods');
  static const EventChannel _ec = EventChannel('screen_guard/events');

  static Stream<dynamic>? _events;

  static Future<void> enableAndroidSecureFlag() async {
    // Android أنت خلصته من MainActivity، بس بنسيبه احتياط
    try { await _mc.invokeMethod('enableSecure'); } catch (_) {}
  }

  static Stream<dynamic> events() {
    _events ??= _ec.receiveBroadcastStream();
    return _events!;
  }
}
