import 'dart:typed_data';

class TryOnFitAnalysis {
  const TryOnFitAnalysis({
    required this.matchScore,
    required this.fitStatus,
    required this.proportionNote,
    required this.colorHarmonyNote,
    required this.styleNote,
    required this.sizeRecommendation,
    required this.improvementTip,
    this.resultImageBytes,
  });

  final int matchScore;
  final String fitStatus;
  final String proportionNote;
  final String colorHarmonyNote;
  final String styleNote;
  final String sizeRecommendation;
  final String improvementTip;
  final Uint8List? resultImageBytes;
}
