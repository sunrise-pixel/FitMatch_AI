import 'dart:typed_data';
import 'dart:ui';

class GarmentItem {
  const GarmentItem({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.bytes,
  });

  final String id;
  final String name;
  final String mimeType;
  final Uint8List bytes;
}

class TorsoLandmarks {
  const TorsoLandmarks({
    required this.leftShoulder,
    required this.rightShoulder,
    required this.leftHip,
    required this.rightHip,
    this.leftShoulderConfidence = 1,
    this.rightShoulderConfidence = 1,
    this.leftHipConfidence = 1,
    this.rightHipConfidence = 1,
  });

  static const fallback = TorsoLandmarks(
    leftShoulder: Offset(0.31, 0.28),
    rightShoulder: Offset(0.69, 0.28),
    leftHip: Offset(0.37, 0.64),
    rightHip: Offset(0.63, 0.64),
  );

  final Offset leftShoulder;
  final Offset rightShoulder;
  final Offset leftHip;
  final Offset rightHip;
  final double leftShoulderConfidence;
  final double rightShoulderConfidence;
  final double leftHipConfidence;
  final double rightHipConfidence;

  bool get isReliable =>
      leftShoulderConfidence >= 0.55 &&
      rightShoulderConfidence >= 0.55 &&
      leftHipConfidence >= 0.55 &&
      rightHipConfidence >= 0.55;

  static TorsoLandmarks lerp(
    TorsoLandmarks begin,
    TorsoLandmarks end,
    double t,
  ) {
    return TorsoLandmarks(
      leftShoulder: Offset.lerp(begin.leftShoulder, end.leftShoulder, t)!,
      rightShoulder: Offset.lerp(begin.rightShoulder, end.rightShoulder, t)!,
      leftHip: Offset.lerp(begin.leftHip, end.leftHip, t)!,
      rightHip: Offset.lerp(begin.rightHip, end.rightHip, t)!,
      leftShoulderConfidence:
          begin.leftShoulderConfidence +
              (end.leftShoulderConfidence - begin.leftShoulderConfidence) * t,
      rightShoulderConfidence:
          begin.rightShoulderConfidence +
              (end.rightShoulderConfidence - begin.rightShoulderConfidence) * t,
      leftHipConfidence:
          begin.leftHipConfidence +
              (end.leftHipConfidence - begin.leftHipConfidence) * t,
      rightHipConfidence:
          begin.rightHipConfidence +
              (end.rightHipConfidence - begin.rightHipConfidence) * t,
    );
  }
}
