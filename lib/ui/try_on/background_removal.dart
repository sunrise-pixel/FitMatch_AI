import 'dart:math' as math;

bool removeSolidBackgroundFromRgba(
  List<int> pixels,
  int width,
  int height,
) {
  if (width < 3 || height < 3 || pixels.length != width * height * 4) {
    throw ArgumentError('Pixel buffer dimensions do not match.');
  }

  final cornerIndices = [
    0,
    (width - 1) * 4,
    ((height - 1) * width) * 4,
    ((height * width) - 1) * 4,
  ];
  if (cornerIndices.every((index) => pixels[index + 3] == 0)) return true;

  final background = List<double>.generate(3, (channel) {
    return cornerIndices.fold<double>(
          0,
          (sum, index) => sum + pixels[index + channel],
        ) /
        cornerIndices.length;
  });
  final cornersAreUniform = cornerIndices.every((index) {
    final distance = math.sqrt(
      math.pow(pixels[index] - background[0], 2) +
          math.pow(pixels[index + 1] - background[1], 2) +
          math.pow(pixels[index + 2] - background[2], 2),
    );
    return distance < 55;
  });
  if (!cornersAreUniform) return false;

  final pixelCount = width * height;
  final visited = List<bool>.filled(pixelCount, false);
  final queue = <int>[];
  const thresholdSquared = 38 * 38;

  void addBackgroundPixel(int index) {
    if (visited[index]) return;
    visited[index] = true;
    final offset = index * 4;
    if (math.pow(pixels[offset] - background[0], 2) +
            math.pow(pixels[offset + 1] - background[1], 2) +
            math.pow(pixels[offset + 2] - background[2], 2) <=
        thresholdSquared) {
      pixels[offset + 3] = 0;
      queue.add(index);
    }
  }

  for (var x = 0; x < width; x++) {
    addBackgroundPixel(x);
    addBackgroundPixel((height - 1) * width + x);
  }
  for (var y = 0; y < height; y++) {
    addBackgroundPixel(y * width);
    addBackgroundPixel(y * width + width - 1);
  }

  for (var cursor = 0; cursor < queue.length; cursor++) {
    final index = queue[cursor];
    final x = index % width;
    if (x > 0) addBackgroundPixel(index - 1);
    if (x + 1 < width) addBackgroundPixel(index + 1);
    if (index >= width) addBackgroundPixel(index - width);
    if (index + width < pixelCount) addBackgroundPixel(index + width);
  }
  return true;
}
