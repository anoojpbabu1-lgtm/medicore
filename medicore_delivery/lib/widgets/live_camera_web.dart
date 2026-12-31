import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;
import '../core/app_colors.dart';

Future<Uint8List?> captureLiveSelfieImpl(BuildContext context) {
  return showDialog<Uint8List>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _WebLiveCameraDialog(),
  );
}

class _WebLiveCameraDialog extends StatefulWidget {
  const _WebLiveCameraDialog();

  @override
  State<_WebLiveCameraDialog> createState() => _WebLiveCameraDialogState();
}

class _WebLiveCameraDialogState extends State<_WebLiveCameraDialog> {
  late final String _viewType;
  late final web.HTMLVideoElement _video;
  web.MediaStream? _stream;
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _viewType = 'live-cam-${DateTime.now().microsecondsSinceEpoch}';
    _video = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.transform = 'scaleX(-1)';

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _video,
    );
    _startCamera();
  }

  Future<void> _startCamera() async {
    try {
      final constraints = web.MediaStreamConstraints(
        video: {'facingMode': 'user'}.jsify()!,
        audio: false.toJS,
      );
      final stream =
          await web.window.navigator.mediaDevices.getUserMedia(constraints).toDart;
      if (!mounted) {
        _stopStream(stream);
        return;
      }
      _stream = stream;
      _video.srcObject = stream;
      await _video.play().toDart;
      if (!mounted) return;
      setState(() => _ready = true);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _error =
            'Could not access webcam. Please allow camera permission in Chrome.',
      );
    }
  }

  void _stopStream([web.MediaStream? stream]) {
    final target = stream ?? _stream;
    if (target == null) return;
    final tracks = target.getTracks().toDart;
    for (final track in tracks) {
      track.stop();
    }
    _stream = null;
  }

  void _capture() {
    final width = _video.videoWidth > 0 ? _video.videoWidth : 640;
    final height = _video.videoHeight > 0 ? _video.videoHeight : 480;
    final canvas = web.HTMLCanvasElement()
      ..width = width
      ..height = height;
    final ctx = canvas.context2D;
    ctx.drawImage(_video, 0, 0, width.toDouble(), height.toDouble());
    final dataUrl = canvas.toDataURL('image/jpeg', 0.9.toJS);
    final commaIdx = dataUrl.indexOf(',');
    final bytes = base64Decode(dataUrl.substring(commaIdx + 1));
    _stopStream();
    Navigator.of(context).pop(bytes);
  }

  @override
  void dispose() {
    _stopStream();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.camera_front_rounded,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Live Face Verification',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      _stopStream();
                      Navigator.of(context).pop(null);
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 280,
                  width: double.infinity,
                  color: Colors.black,
                  child: _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            HtmlElementView(viewType: _viewType),
                            if (!_ready)
                              const Center(
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                              ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        _stopStream();
                        Navigator.of(context).pop(null);
                      },
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _ready ? _capture : null,
                      icon: const Icon(Icons.camera_alt_rounded, size: 18),
                      label: const Text('Capture & Verify'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
