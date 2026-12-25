import '../models/analysis_result.dart';

/// Contract between the Flutter UI and the spray-coverage measurement engine.
///
/// Step 1 uses [FakeCoverageAnalyzer]. Later steps can plug in a real
/// on-device OpenCV implementation without changing any screen code.
abstract class CoverageAnalyzer {
  Future<AnalysisResult> analyze(String imagePath);
}
