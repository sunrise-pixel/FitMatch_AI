import 'dart:ui';

import 'package:fitmatch_ai_flutter/models/garment_item.dart';
import 'package:fitmatch_ai_flutter/widgets/garment_overlay.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fallback proportions position the garment inside the camera frame', () {
    const frame = Size(400, 800);

    final rect = GarmentOverlay.calculateGarmentRect(frame);

    expect(rect.left, greaterThan(0));
    expect(rect.right, lessThan(frame.width));
    expect(rect.top, greaterThan(0));
    expect(rect.bottom, lessThan(frame.height));
    expect(rect.height, greaterThan(rect.width));
  });

  test('detected shoulder and hip landmarks size the garment dynamically', () {
    const frame = Size(400, 800);
    const landmarks = TorsoLandmarks(
      leftShoulder: Offset(0.2, 0.25),
      rightShoulder: Offset(0.8, 0.25),
      leftHip: Offset(0.3, 0.6),
      rightHip: Offset(0.7, 0.6),
    );

    final rect = GarmentOverlay.calculateGarmentRect(
      frame,
      landmarks: landmarks,
    );

    expect(rect.left, closeTo(76, 0.01));
    expect(rect.right, closeTo(324, 0.01));
    expect(rect.top, closeTo(171.2, 0.01));
    expect(rect.bottom, closeTo(502.4, 0.01));
  });

  test('camera rotation is applied to source landmarks before sizing', () {
    const frame = Size(400, 800);
    const landmarks = TorsoLandmarks(
      leftShoulder: Offset(0.25, 0.75),
      rightShoulder: Offset(0.25, 0.25),
      leftHip: Offset(0.65, 0.7),
      rightHip: Offset(0.65, 0.3),
    );

    final rect = GarmentOverlay.calculateGarmentRect(
      frame,
      landmarks: landmarks,
      rotationQuarterTurns: 1,
    );

    expect(rect.left, closeTo(76, 0.01));
    expect(rect.right, closeTo(324, 0.01));
    expect(rect.top, closeTo(171.2, 0.01));
    expect(rect.bottom, closeTo(502.4, 0.01));
  });

  test('low-confidence landmarks hide the garment', () {
    const frame = Size(400, 800);
    const landmarks = TorsoLandmarks(
      leftShoulder: Offset(0.2, 0.25),
      rightShoulder: Offset(0.8, 0.25),
      leftHip: Offset(0.3, 0.6),
      rightHip: Offset(0.7, 0.6),
      leftHipConfidence: 0.3,
    );

    expect(
      GarmentOverlay.calculateGarmentRect(frame, landmarks: landmarks),
      Rect.zero,
    );
  });

  test('invalid landmarks do not render an arbitrary garment position', () {
    const frame = Size(400, 800);
    const invalidLandmarks = TorsoLandmarks(
      leftShoulder: Offset(0.3, 0.6),
      rightShoulder: Offset(0.7, 0.6),
      leftHip: Offset(0.35, 0.4),
      rightHip: Offset(0.65, 0.4),
    );

    final withInvalidLandmarks = GarmentOverlay.calculateGarmentRect(
      frame,
      landmarks: invalidLandmarks,
    );
    expect(withInvalidLandmarks, Rect.zero);
  });
}
