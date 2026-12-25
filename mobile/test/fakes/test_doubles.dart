import 'package:spray_coverage_checker/models/analysis_exception.dart';
import 'package:spray_coverage_checker/models/analysis_result.dart';
import 'package:spray_coverage_checker/services/coverage_analyzer.dart';
import 'package:spray_coverage_checker/services/image_selection_service.dart';

/// Controllable fake image selector for widget tests.
class FakeImageSelectionService implements ImageSelectionService {
  FakeImageSelectionService({
    this.cameraPath,
    this.galleryPath,
    this.lostImagePath,
    this.errorToThrow,
  });

  String? cameraPath;
  String? galleryPath;
  String? lostImagePath;
  AnalysisException? errorToThrow;
  int cameraCalls = 0;

  @override
  Future<String?> pickFromCamera() async {
    cameraCalls += 1;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return cameraPath;
  }

  @override
  Future<String?> pickFromGallery() async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return galleryPath;
  }

  @override
  Future<String?> retrieveLostImage() async {
    return lostImagePath;
  }
}

/// Analyzer that fails a configurable number of times before succeeding.
class FlakyFakeAnalyzer implements CoverageAnalyzer {
  FlakyFakeAnalyzer({
    required this.failCount,
    required this.delegate,
    this.errorMessage = 'Temporary failure while checking photo.',
  });

  final int failCount;
  final CoverageAnalyzer delegate;
  final String errorMessage;
  int calls = 0;

  @override
  Future<AnalysisResult> analyze(String imagePath) async {
    calls += 1;
    if (calls <= failCount) {
      throw AnalysisException(AppErrorKind.analysisFailed, errorMessage);
    }
    return delegate.analyze(imagePath);
  }
}
