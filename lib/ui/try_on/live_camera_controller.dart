import 'dart:typed_data';

class LiveCameraController {
  Future<Uint8List?> Function()? _captureCallback;
  void Function(Uint8List bytes, String filename)? _downloadCallback;

  void attach({
    required Future<Uint8List?> Function() onCapture,
    void Function(Uint8List bytes, String filename)? onDownload,
  }) {
    _captureCallback = onCapture;
    _downloadCallback = onDownload;
  }

  void detach() {
    _captureCallback = null;
    _downloadCallback = null;
  }

  Future<Uint8List?> capture() async {
    final callback = _captureCallback;
    if (callback == null) return null;
    return callback();
  }

  void downloadImage(Uint8List bytes, {String filename = 'zeta_livefit_tryon.png'}) {
    _downloadCallback?.call(bytes, filename);
  }
}
