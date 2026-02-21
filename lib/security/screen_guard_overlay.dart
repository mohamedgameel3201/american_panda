import 'dart:async';
import 'package:flutter/material.dart';
import 'screen_guard.dart';

class ScreenGuardOverlay extends StatefulWidget {
  final Widget child;
  const ScreenGuardOverlay({super.key, required this.child});

  @override
  State<ScreenGuardOverlay> createState() => _ScreenGuardOverlayState();
}

class _ScreenGuardOverlayState extends State<ScreenGuardOverlay> {
  StreamSubscription? _sub;
  bool _blocked = false;

  @override
  void initState() {
    super.initState();

    _sub = ScreenGuard.events().listen((event) {
      if (event is Map) {
        final type = event['type'];
        if (type == 'capture') {
          final captured = event['captured'] == true;
          if (mounted) setState(() => _blocked = captured);
        } else if (type == 'screenshot') {
          // اختياري: اعمل Log / Analytics / API call
        }
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,

        if (_blocked)
          const Positioned.fill(
            child: ColoredBox(
              color: Colors.black,
              child: Center(
                child: Text(
                  'لا يمكن عرض المحتوى أثناء تسجيل الشاشة',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
