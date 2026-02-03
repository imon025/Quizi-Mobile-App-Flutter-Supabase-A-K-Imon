import 'dart:async';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Conditional imports for web interop
import 'web_interop_stub.dart'
    if (dart.library.js_util) 'web_interop_web.dart'
    if (dart.library.html) 'web_interop_web.dart';

class ProctoringService {
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: true, 
      enableTracking: true,
      minFaceSize: 0.1,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  CameraController? _cameraController;
  CameraDescription? _cameraDescription;
  bool _isServiceActive = false;
  
  // Reactive Notifiers for UI
  final ValueNotifier<bool> isFaceDetectedNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<String?> currentViolationReasonNotifier = ValueNotifier<String?>(null);

  final _webInterop = getWebInterop();

  final Function(int) onViolation;
  final Function(String) onWarning;

  ProctoringService({required this.onViolation, required this.onWarning});

  Future<void> initialize(CameraDescription camera) async {
    _cameraDescription = camera;
    _cameraController = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await _cameraController!.initialize();
    _isServiceActive = true;
    
    if (!kIsWeb) {
      _cameraController!.startImageStream(_processImage).catchError((e) {
        debugPrint('Image stream error: $e');
      });
    } else {
      _startWebProctoring();
    }
  }

  void _processImage(CameraImage image) async {
    if (!_isServiceActive || _cameraDescription == null) return;
    
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    // DYNAMIC ROTATION based on sensor orientation
    final rotation = InputImageRotationValue.fromRawValue(_cameraDescription!.sensorOrientation) 
        ?? InputImageRotation.rotation90deg;

    final InputImageMetadata metadata = InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: rotation, 
      format: InputImageFormatValue.fromRawValue(image.format.raw) ?? InputImageFormat.nv21,
      bytesPerRow: image.planes[0].bytesPerRow,
    );

    final inputImage = InputImage.fromBytes(bytes: bytes, metadata: metadata);
    final faces = await _faceDetector.processImage(inputImage);

    if (faces.isNotEmpty) {
      final face = faces.first;
      double yaw = face.headEulerAngleY ?? 0;
      double pitch = face.headEulerAngleX ?? 0;
      double roll = face.headEulerAngleZ ?? 0;
      double? leftEye = face.leftEyeOpenProbability;
      double? rightEye = face.rightEyeOpenProbability;

      // PRO-GRADE STRICT THRESHOLDS
      // Allowed: Yaw up to ±25°, Pitch up to -5° to +40°, Roll up to ±25°
      bool isLookingAway = yaw.abs() > 25 || pitch < -5 || pitch > 40 || roll.abs() > 25;
      bool eyesClosed = (leftEye != null && leftEye < 0.75) || (rightEye != null && rightEye < 0.75);

      if (isLookingAway) {
        isFaceDetectedNotifier.value = false;
        currentViolationReasonNotifier.value = 'Head Turned/Looked Away';
      } else if (eyesClosed) {
        isFaceDetectedNotifier.value = false;
        currentViolationReasonNotifier.value = 'Eyes Closed/Not Focused';
      } else {
        isFaceDetectedNotifier.value = true;
        currentViolationReasonNotifier.value = null;
      }
    } else {
      isFaceDetectedNotifier.value = false;
      currentViolationReasonNotifier.value = 'Face Not Detected';
    }
  }

  void _startWebProctoring() {
    if (!kIsWeb) return;
    try {
      _webInterop.startDetection();
      
      Timer.periodic(const Duration(milliseconds: 600), (timer) {
        if (!_isServiceActive) {
          timer.cancel();
          return;
        }
        final state = _webInterop.getProctoringState();
        if (state != null) {
          isFaceDetectedNotifier.value = state['isFaceDetected'] as bool;
          currentViolationReasonNotifier.value = state['violationReason'] as String;
        }
      });
    } catch (e) {
      debugPrint('Web Interop Manager Error: $e');
    }
  }

  Widget getCameraPreview() {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return Container(
        color: Colors.black,
        child: const Center(child: Icon(Icons.videocam_off, color: Colors.white)),
      );
    }
    return AspectRatio(
      aspectRatio: _cameraController!.value.aspectRatio,
      child: CameraPreview(_cameraController!),
    );
  }

  void dispose() {
    _isServiceActive = false;
    if (_cameraController != null && _cameraController!.value.isStreamingImages) {
       _cameraController?.stopImageStream();
    }
    _cameraController?.dispose();
    if (!kIsWeb) {
      _faceDetector.close();
    }
    isFaceDetectedNotifier.dispose();
    currentViolationReasonNotifier.dispose();
  }

  void toggleFullscreen(bool enable) {
    _webInterop.toggleFullscreen(enable);
  }

  bool isFullscreen() {
    return _webInterop.isFullscreen();
  }
}
