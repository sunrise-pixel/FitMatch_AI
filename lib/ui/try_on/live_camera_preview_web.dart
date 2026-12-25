import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:js_util' as js_util;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';

import 'background_removal.dart';
import 'live_camera_controller.dart';

final Map<String, html.DivElement> _cameraElements = {};
final Set<String> _registeredViewTypes = {};
int _nextCameraViewId = 0;

class LiveCameraPreview extends StatefulWidget {
  const LiveCameraPreview({
    super.key,
    required this.onReady,
    required this.onError,
    required this.onBodyTracking,
    required this.onGarmentReady,
    required this.garmentBytes,
    required this.garmentMimeType,
    this.garmentCategory = 'top',
    this.controller,
  });

  final VoidCallback onReady;
  final ValueChanged<String> onError;
  final ValueChanged<bool> onBodyTracking;
  final ValueChanged<bool> onGarmentReady;
  final Uint8List? garmentBytes;
  final String garmentMimeType;
  final String garmentCategory;
  final LiveCameraController? controller;

  @override
  State<LiveCameraPreview> createState() => _LiveCameraPreviewState();
}

class _LiveCameraPreviewState extends State<LiveCameraPreview> {
  late final String _viewType;
  late final html.VideoElement _video;
  late final html.CanvasElement _garmentCanvas;
  html.MediaStream? _stream;
  html.CanvasElement? _garmentImage;
  String? _garmentObjectUrl;
  dynamic _pose;
  Timer? _trackingTimer;
  bool _bodyTracked = false;

  @override
  void initState() {
    super.initState();
    _viewType = 'fitmatch-live-camera-${_nextCameraViewId++}';
    final root = html.DivElement()
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.position = 'relative'
      ..style.overflow = 'hidden'
      ..style.backgroundColor = '#171411';
    final video = html.VideoElement()
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true');
    _video = video;
    video.style
      ..position = 'absolute'
      ..width = '100%'
      ..height = '100%'
      ..objectFit = 'cover'
      ..transform = 'scaleX(-1)';
    _garmentCanvas = html.CanvasElement();
    _garmentCanvas.style
      ..position = 'absolute'
      ..top = '0'
      ..right = '0'
      ..bottom = '0'
      ..left = '0'
      ..width = '100%'
      ..height = '100%'
      ..pointerEvents = 'none';
    root.children
      ..add(video)
      ..add(_garmentCanvas);
    _cameraElements[_viewType] = root;
    if (_registeredViewTypes.add(_viewType)) {
      ui_web.platformViewRegistry.registerViewFactory(
        _viewType,
        (int viewId) => _cameraElements[_viewType]!,
      );
    }
    unawaited(_loadGarment());
    unawaited(_startCamera(video));
    widget.controller?.attach(
      onCapture: _captureComposite,
      onDownload: _downloadBytes,
    );
  }

  @override
  void didUpdateWidget(covariant LiveCameraPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.garmentBytes != widget.garmentBytes ||
        oldWidget.garmentMimeType != widget.garmentMimeType) {
      unawaited(_loadGarment());
    }
  }

  Future<void> _startCamera(html.VideoElement video) async {
    try {
      final mediaDevices = html.window.navigator.mediaDevices;
      if (mediaDevices == null) {
        if (mounted)
          widget.onError('Browser ini tidak mendukung akses kamera.');
        return;
      }
      _stream = await mediaDevices.getUserMedia({
        'video': {'facingMode': 'user'},
        'audio': false,
      });
      video.srcObject = _stream;
      await video.play();
      if (!mounted) return;
      widget.onReady();
      await _startPoseTracking();
    } catch (error) {
      if (!mounted) return;
      final message = error.toString();
      _stopCameraStream();
      widget.controller?.detach();
    _trackingTimer?.cancel();
      _clearGarment();
      _setBodyTracked(false);
      if (message.contains('NotAllowedError') ||
          message.contains('PermissionDeniedError')) {
        widget.onError(
          'Izin kamera ditolak. Izinkan kamera di browser lalu coba lagi.',
        );
      } else if (message.contains('NotFoundError')) {
        widget.onError('Kamera tidak ditemukan pada perangkat ini.');
      } else {
        widget
            .onError('Kamera atau pelacakan tubuh gagal diaktifkan: $message');
      }
    }
  }

  Future<void> _startPoseTracking() async {
    final startPose = js_util.getProperty<dynamic>(
      html.window,
      'fitMatchStartPoseTracking',
    );
    if (startPose == null) {
      throw StateError('Library pelacakan tubuh tidak tersedia.');
    }
    final promise = js_util.callMethod<dynamic>(
      html.window,
      'fitMatchStartPoseTracking',
      [_video, _garmentCanvas],
    );
    _pose = await js_util.promiseToFuture<dynamic>(promise);
    if (_garmentImage != null) {
      js_util.callMethod<void>(
        _pose,
        'setGarment',
        [_garmentImage, widget.garmentCategory],
      );
    }
    _trackingTimer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _syncTrackingState(),
    );
  }

  void _syncTrackingState() {
    final error = _garmentCanvas.getAttribute('data-error');
    if (error != null && error.isNotEmpty) {
      widget.controller?.detach();
    _trackingTimer?.cancel();
      _trackingTimer = null;
      if (_pose != null) {
        js_util.callMethod<void>(_pose, 'stop', []);
        _pose = null;
      }
      _stopCameraStream();
      _clearGarment();
      _setBodyTracked(false);
      if (mounted) widget.onError('Pelacakan tubuh berhenti: $error');
      return;
    }
    _setBodyTracked(_garmentCanvas.getAttribute('data-tracking') == 'true');
  }

  Future<void> _loadGarment() async {
    final bytes = widget.garmentBytes;
    _garmentImage = null;
    _clearGarment();
    if (_pose != null) {
      js_util.callMethod<void>(_pose, 'setGarment', [null]);
    }
    if (bytes == null) {
      _revokeGarmentUrl();
      return;
    }
    _revokeGarmentUrl();
    final blob = html.Blob([bytes], widget.garmentMimeType);
    final url = html.Url.createObjectUrlFromBlob(blob);
    _garmentObjectUrl = url;
    final image = html.ImageElement(src: url);
    await image.onLoad.first;
    if (!mounted || url != _garmentObjectUrl) return;
    final result = _removeSolidBackground(image);
    final trimmed =
        result.ready ? _trimTransparentBackground(result.image) : result;
    _garmentImage = trimmed.image;
    if (_pose != null) {
      js_util.callMethod<void>(
        _pose,
        'setGarment',
        [trimmed.ready ? trimmed.image : null],
      );
    }
    widget.onGarmentReady(trimmed.ready);
  }

  ({html.CanvasElement image, bool ready}) _removeSolidBackground(
    html.ImageElement source,
  ) {
    final scale = math.min(
      1.0,
      700 / math.max(source.naturalWidth, source.naturalHeight),
    );
    final width = (source.naturalWidth * scale).round();
    final height = (source.naturalHeight * scale).round();
    final canvas = html.CanvasElement(width: width, height: height);
    final context = canvas.context2D;
    context.drawImageScaled(source, 0, 0, width, height);
    if (width < 3 || height < 3) return (image: canvas, ready: false);

    final imageData = context.getImageData(0, 0, width, height);
    final pixels = imageData.data;
    final ready = removeSolidBackgroundFromRgba(pixels, width, height);
    if (!ready) return (image: canvas, ready: false);
    context.putImageData(imageData, 0, 0);
    return (image: canvas, ready: true);
  }

  ({html.CanvasElement image, bool ready}) _trimTransparentBackground(
    html.CanvasElement source,
  ) {
    final width = source.width ?? 0;
    final height = source.height ?? 0;
    if (width < 1 || height < 1) return (image: source, ready: false);

    final pixels = source.context2D.getImageData(0, 0, width, height).data;
    var left = width;
    var top = height;
    var right = -1;
    var bottom = -1;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (pixels[(y * width + x) * 4 + 3] <= 12) continue;
        if (x < left) left = x;
        if (x > right) right = x;
        if (y < top) top = y;
        if (y > bottom) bottom = y;
      }
    }
    if (right < left || bottom < top) {
      return (image: source, ready: false);
    }

    final padding = ((math.max(right - left, bottom - top)) * 0.015).round();
    left = math.max(0, left - padding);
    top = math.max(0, top - padding);
    right = math.min(width - 1, right + padding);
    bottom = math.min(height - 1, bottom + padding);
    final cropWidth = right - left + 1;
    final cropHeight = bottom - top + 1;
    final cropped = html.CanvasElement(width: cropWidth, height: cropHeight);
    cropped.context2D.drawImageScaledFromSource(
      source,
      left,
      top,
      cropWidth,
      cropHeight,
      0,
      0,
      cropWidth,
      cropHeight,
    );
    return (image: cropped, ready: true);
  }

  void _clearGarment() {
    final canvasWidth = _garmentCanvas.width ?? 0;
    final canvasHeight = _garmentCanvas.height ?? 0;
    if (canvasWidth > 0 && canvasHeight > 0) {
      _garmentCanvas.context2D.clearRect(
        0,
        0,
        canvasWidth,
        canvasHeight,
      );
    }
  }

  void _setBodyTracked(bool tracked) {
    if (_bodyTracked == tracked) return;
    _bodyTracked = tracked;
    widget.onBodyTracking(tracked);
  }

  void _revokeGarmentUrl() {
    final url = _garmentObjectUrl;
    if (url == null) return;
    html.Url.revokeObjectUrl(url);
    _garmentObjectUrl = null;
  }

  void _stopCameraStream() {
    for (final track in _stream?.getTracks() ?? <html.MediaStreamTrack>[]) {
      track.stop();
    }
    _stream = null;
  }

  @override
  void dispose() {
    widget.controller?.detach();
    _trackingTimer?.cancel();
    if (_pose != null) {
      js_util.callMethod<void>(_pose, 'stop', []);
    }
    _stopCameraStream();
    _revokeGarmentUrl();
    _cameraElements.remove(_viewType);
    super.dispose();
  }

  Future<Uint8List?> _captureComposite() async {
    try {
      final dataUrl = js_util.callMethod<String?>(
        html.window,
        'fitmatchCaptureTryOn',
        [_video, _garmentCanvas],
      );
      if (dataUrl == null || !dataUrl.contains(',')) return null;
      final base64Part = dataUrl.split(',').last;
      return base64Decode(base64Part);
    } catch (_) {
      return null;
    }
  }

  void _downloadBytes(Uint8List bytes, String filename) {
    final blob = html.Blob([bytes], 'image/png');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.AnchorElement(href: url)
      ..setAttribute('download', filename)
      ..style.display = 'none';
    html.document.body?.children.add(anchor);
    anchor.click();
    anchor.remove();
    html.Url.revokeObjectUrl(url);
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _viewType);
}
