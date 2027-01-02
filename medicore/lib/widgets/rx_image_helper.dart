import 'dart:convert';
import 'dart:typed_data';
import 'rx_image_helper_stub.dart'
    if (dart.library.js_interop) 'rx_image_helper_web.dart' as impl;

const int maxRxUploadBytes = 5 * 1024 * 1024; // 5 MB

/// Validates [rawBytes] is <= 5 MB, compresses if needed for Firestore storage,
/// and returns a `data:image/jpeg;base64,...` URI.
Future<String> encodePrescriptionImageDataUrl(Uint8List rawBytes) async {
  if (rawBytes.lengthInBytes > maxRxUploadBytes) {
    throw Exception('Prescription image must be 5 MB or less.');
  }
  final prepared = await impl.compressRxBytesIfNeeded(rawBytes);
  return 'data:image/jpeg;base64,${base64Encode(prepared)}';
}
