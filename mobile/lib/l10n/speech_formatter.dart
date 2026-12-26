import '../models/analysis_exception.dart';
import 'app_localizations.dart';
import 'localized_messages.dart';

/// Builds natural, short spoken sentences from ARB templates.
class SpeechFormatter {
  const SpeechFormatter._();

  /// Reads percentages naturally in each language:
  /// e.g. `25.34` -> `"25 point 3 percent"` (en), `"25 புள்ளி 3 சதவீதம்"` (ta),
  /// `"25 పాయింట్ 3 శాతం"` (te), `"25 दशमलव 3 प्रतिशत"` (hi).
  static String formatPercentForSpeech(AppLocalizations l10n, double percent) {
    final rounded = percent.toStringAsFixed(1);
    final parts = rounded.split('.');
    final whole = parts[0];
    final decimal = parts.length > 1 ? parts[1] : '0';
    if (decimal == '0') {
      return l10n.speechPercentWhole(whole);
    }
    return l10n.speechPercentDecimal(whole, decimal);
  }

  static String buildResultSpeech(
    AppLocalizations l10n, {
    required double coveragePercent,
    required bool isDemoData,
    required List<String> displayWarnings,
  }) {
    final parts = <String>[];
    if (isDemoData) {
      parts.add(l10n.speechResultDemoNote);
    }
    parts.add(l10n.speechResultIntro(formatPercentForSpeech(l10n, coveragePercent)));
    if (displayWarnings.isNotEmpty) {
      parts.add(l10n.speechResultWarningsIntro);
      parts.addAll(displayWarnings);
    }
    parts.add(l10n.speechResultNextAction);
    return parts.join(' ');
  }

  static String buildErrorSpeech(AppLocalizations l10n, AnalysisException exc) {
    return buildErrorSpeechFromText(l10n, LocalizedMessages.errorText(l10n, exc));
  }

  static String buildErrorSpeechFromText(AppLocalizations l10n, String localizedError) {
    return '${l10n.speechErrorPrefix} $localizedError ${l10n.speechErrorNextAction}';
  }
}
