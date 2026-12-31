import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

Future<Uint8List?> captureLiveSelfieImpl(BuildContext context) async {
  final photo = await ImagePicker().pickImage(
    source: ImageSource.camera,
    preferredCameraDevice: CameraDevice.front,
    imageQuality: 85,
    maxWidth: 900,
  );
  if (photo == null) return null;
  return photo.readAsBytes();
}
