import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

Future<Uint8List> compressRxBytesIfNeeded(Uint8List rawBytes) async {
  // Already comfortably fits inside a Firestore document (< 650 KB)
  if (rawBytes.lengthInBytes <= 650 * 1024) {
    return rawBytes;
  }

  try {
    final blob = web.Blob(
      [rawBytes.toJS].toJS,
      web.BlobPropertyBag(type: 'image/jpeg'),
    );
    final url = web.URL.createObjectURL(blob);
    final img = web.HTMLImageElement();
    final completer = Completer<void>();
    img.onLoad.listen((_) {
      if (!completer.isCompleted) completer.complete();
    });
    img.onError.listen((_) {
      if (!completer.isCompleted) completer.completeError('Image load failed');
    });
    img.src = url;
    await completer.future.timeout(const Duration(seconds: 6));
    web.URL.revokeObjectURL(url);

    final origW = img.naturalWidth > 0 ? img.naturalWidth : 1600;
    final origH = img.naturalHeight > 0 ? img.naturalHeight : 1600;
    const maxDim = 1600;
    final scale = (origW > maxDim || origH > maxDim)
        ? (origW > origH ? maxDim / origW : maxDim / origH)
        : 1.0;
    final targetW = (origW * scale).round().clamp(1, maxDim);
    final targetH = (origH * scale).round().clamp(1, maxDim);

    final canvas = web.HTMLCanvasElement()
      ..width = targetW
      ..height = targetH;
    canvas.context2D.drawImage(
      img,
      0,
      0,
      targetW.toDouble(),
      targetH.toDouble(),
    );

    for (final q in [0.85, 0.72, 0.58]) {
      final dataUrl = canvas.toDataURL('image/jpeg', q.toJS);
      final bytes = base64Decode(dataUrl.split(',').last);
      if (bytes.lengthInBytes <= 650 * 1024 || q == 0.58) {
        return bytes;
      }
    }
  } catch (_) {}

  return rawBytes;
}
