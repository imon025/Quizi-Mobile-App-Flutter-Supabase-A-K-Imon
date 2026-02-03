// ignore_for_file: deprecated_member_use, avoid_web_libraries_in_flutter
import 'dart:js' as js;
import 'package:flutter/foundation.dart';
import 'web_interop_provider.dart';

class WebInteropImpl implements WebInterop {
  @override
  void startDetection() {
    try {
      js.context['proctoring'].callMethod('startDetection');
    } catch (e) {
      debugPrint('Web JS Interop Error (startDetection): $e');
    }
  }

  @override
  Map<String, dynamic>? getProctoringState() {
    try {
      final state = js.context['proctoring'];
      if (state != null) {
        return {
          'isFaceDetected': state['isFaceDetected'] as bool,
          'violationReason': state['violationReason'] as String,
        };
      }
    } catch (e) {
      debugPrint('Web JS Interop Error (getProctoringState): $e');
    }
    return null;
  }

  @override
  void toggleFullscreen(bool enable) {
    try {
      js.context['proctoring'].callMethod('toggleFullscreen', [enable]);
    } catch (e) {
      debugPrint('Web JS Interop Error (toggleFullscreen): $e');
    }
  }

  @override
  bool isFullscreen() {
    try {
      return js.context['proctoring'].callMethod('isFullscreen') as bool;
    } catch (e) {
      debugPrint('Web JS Interop Error (isFullscreen): $e');
    }
    return false;
  }
}

WebInterop getWebInterop() => WebInteropImpl();
