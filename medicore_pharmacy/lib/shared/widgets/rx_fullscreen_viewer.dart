import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../../core/app_colors.dart';

/// Builds an image widget from either a `data:image/...;base64,...` URI or a network URL.
Widget buildRxImageWidget(
  String url, {
  BoxFit fit = BoxFit.cover,
  required Widget Function() fallback,
}) {
  if (url.startsWith('data:image')) {
    try {
      final bytes = base64Decode(url.split(',').last);
      return Image.memory(
        bytes,
        fit: fit,
        errorBuilder: (_, _, _) => fallback(),
      );
    } catch (_) {
      return fallback();
    }
  }
  return Image.network(
    url,
    fit: fit,
    errorBuilder: (_, _, _) => fallback(),
  );
}

/// Opens a full-screen zoomable prescription viewer with +, -, Reset, and pinch/pan.
Future<void> openRxFullScreenViewer(
  BuildContext context, {
  required String title,
  required String imageUrl,
  String? subtitle,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => RxFullScreenViewer(
        title: title,
        imageUrl: imageUrl,
        subtitle: subtitle,
      ),
    ),
  );
}

class RxFullScreenViewer extends StatefulWidget {
  const RxFullScreenViewer({
    super.key,
    required this.title,
    required this.imageUrl,
    this.subtitle,
  });

  final String title;
  final String imageUrl;
  final String? subtitle;

  @override
  State<RxFullScreenViewer> createState() => _RxFullScreenViewerState();
}

class _RxFullScreenViewerState extends State<RxFullScreenViewer> {
  final TransformationController _controller = TransformationController();
  double _scale = 1.0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setScale(double nextScale) {
    final clamped = nextScale.clamp(1.0, 6.0);
    setState(() {
      _scale = clamped;
      _controller.value = Matrix4.identity()..scaleByDouble(clamped, clamped, 1.0, 1.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101014),
      appBar: AppBar(
        backgroundColor: const Color(0xFF18181F),
        foregroundColor: AppColors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.white,
              ),
            ),
            if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
              Text(
                widget.subtitle!,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFFBDB8C7),
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Zoom Out',
            onPressed: _scale > 1.0 ? () => _setScale(_scale - 0.5) : null,
            icon: const Icon(Icons.zoom_out_rounded),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                '${(_scale * 100).round()}%',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Zoom In',
            onPressed: _scale < 6.0 ? () => _setScale(_scale + 0.5) : null,
            icon: const Icon(Icons.zoom_in_rounded),
          ),
          TextButton(
            onPressed: () => _setScale(1.0),
            child: const Text(
              'Reset',
              style: TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          transformationController: _controller,
          minScale: 1.0,
          maxScale: 6.0,
          panEnabled: true,
          scaleEnabled: true,
          onInteractionEnd: (_) {
            setState(() {
              _scale = _controller.value.getMaxScaleOnAxis().clamp(1.0, 6.0);
            });
          },
          child: SizedBox.expand(
            child: buildRxImageWidget(
              widget.imageUrl,
              fit: BoxFit.contain,
              fallback: () => const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.broken_image_outlined,
                      size: 48,
                      color: Color(0xFFBDB8C7),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Could not display prescription image',
                      style: TextStyle(color: Color(0xFFBDB8C7)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
