abstract class WebInterop {
  void startDetection();
  Map<String, dynamic>? getProctoringState();
  void toggleFullscreen(bool enable);
  bool isFullscreen();
}

WebInterop getWebInterop() => throw UnsupportedError('Cannot create a WebInterop without dart:html or dart:js');
