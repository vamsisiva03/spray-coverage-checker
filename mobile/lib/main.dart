import 'package:material_ui/material_ui.dart';

import 'l10n/app_strings.dart';
import 'screens/home_screen.dart';
import 'services/coverage_analyzer.dart';
import 'services/image_selection_service.dart';
import 'services/opencv_coverage_analyzer.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    SprayCoverageApp(
      imageSelector: DeviceImageSelectionService(),
      analyzer: const OpenCvCoverageAnalyzer(),
    ),
  );
}

/// Root widget wiring theme and injected services (easy to swap in tests).
class SprayCoverageApp extends StatelessWidget {
  const SprayCoverageApp({
    required this.imageSelector,
    required this.analyzer,
    super.key,
  });

  final ImageSelectionService imageSelector;
  final CoverageAnalyzer analyzer;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: HomeScreen(
        imageSelector: imageSelector,
        analyzer: analyzer,
      ),
    );
  }
}
