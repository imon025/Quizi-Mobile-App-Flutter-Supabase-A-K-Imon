import 'web_interop_provider.dart';

class WebInteropImpl implements WebInterop {
  @override
  void startDetection() {
    // No-op on non-web platforms
  }

  @override
  Map<String, dynamic>? getProctoringState() {
    return null;
  }

  @override
  void toggleFullscreen(bool enable) {
    // No-op
  }

  @override
  bool isFullscreen() {
    return true; // Not applicable on mobile/stub
  }
}

WebInterop getWebInterop() => WebInteropImpl();
