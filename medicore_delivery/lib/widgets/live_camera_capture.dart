import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'live_camera_stub.dart'
    if (dart.library.js_interop) 'live_camera_web.dart' as impl;

/// Captures a live front-camera selfie on both mobile (native camera) and Chrome Web (live webcam).
Future<Uint8List?> captureLiveSelfie(BuildContext context) {
  return impl.captureLiveSelfieImpl(context);
}
