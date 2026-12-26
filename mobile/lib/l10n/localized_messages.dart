import 'package:intl/intl.dart';

import '../models/analysis_exception.dart';
import '../models/history_entry.dart';
import '../models/warning_record.dart';
import 'app_localizations.dart';

/// Stable codes for translatable leaf-position quick labels.
class LeafLabelCode {
  const LeafLabelCode._();

  static const String topLeaf = 'top_leaf';
  static const String middleLeaf = 'middle_leaf';
  static const String bottomLeaf = 'bottom_leaf';

  static const List<String> all = <String>[topLeaf, middleLeaf, bottomLeaf];
}

/// Maps structured error kinds, warning codes, label codes, numbers, and dates
/// into the currently selected language.
class LocalizedMessages {
  const LocalizedMessages._();

  static String formatDecimal(
    AppLocalizations l10n,
    double value, {
    int fractionDigits = 1,
  }) {
    final fmt = NumberFormat.decimalPatternDigits(
      locale: l10n.localeName,
      decimalDigits: fractionDigits,
    );
    return fmt.format(value);
  }

  static String formatInteger(AppLocalizations l10n, int value) {
    return NumberFormat.decimalPattern(l10n.localeName).format(value);
  }

  static String formatPercent(
    AppLocalizations l10n,
    double value, {
    int fractionDigits = 2,
  }) {
    return '${formatDecimal(l10n, value, fractionDigits: fractionDigits)}%';
  }

  static String formatDateTime(AppLocalizations l10n, DateTime dt) {
    final date = DateFormat.yMMMd(l10n.localeName).format(dt);
    final time = DateFormat.jm(l10n.localeName).format(dt);
    return '$date  $time';
  }

  static String leafLabel(AppLocalizations l10n, String code) {
    switch (code) {
      case LeafLabelCode.topLeaf:
        return l10n.quickLabelTopLeaf;
      case LeafLabelCode.middleLeaf:
        return l10n.quickLabelMiddleLeaf;
      case LeafLabelCode.bottomLeaf:
        return l10n.quickLabelBottomLeaf;
      default:
        return code;
    }
  }

  /// Displays translatable preset label codes in the active language, and
  /// NEVER translates custom labels typed by the user.
  static String? displayEntryLabel(AppLocalizations l10n, HistoryEntry entry) {
    if (entry.labelCode != null && entry.labelCode!.isNotEmpty) {
      return leafLabel(l10n, entry.labelCode!);
    }
    return entry.label;
  }

  static String warningText(AppLocalizations l10n, WarningRecord record) {
    switch (record.code) {
      case WarningRecord.codeNoReferenceCard:
        return l10n.warningNoReferenceCard;
      case WarningRecord.codeFullFrameMode:
        return l10n.warningFullFrameMode;
      case WarningRecord.codePaperLongSideLow:
        final longSide = double.tryParse(record.params['longSide'] ?? '');
        final recommended = double.tryParse(record.params['recommended'] ?? '');
        return l10n.warningPaperLongSideLow(
          longSide == null ? (record.params['longSide'] ?? '') : formatInteger(l10n, longSide.round()),
          recommended == null
              ? (record.params['recommended'] ?? '')
              : formatInteger(l10n, recommended.round()),
        );
      case WarningRecord.codeHistorySaveFailed:
        return l10n.historySaveFailedWarning;
      case WarningRecord.codeHistoryCorrupt:
        return l10n.warningHistoryCorruptWithBackup(record.params['backupPath'] ?? '');
      case WarningRecord.codeLegacyRaw:
      default:
        return record.params['text'] ?? '';
    }
  }

  static String warningFromRawText(AppLocalizations l10n, String rawWarning) {
    return warningText(l10n, WarningRecord.fromLegacyText(rawWarning));
  }

  static String errorText(AppLocalizations l10n, AnalysisException exc) {
    switch (exc.kind) {
      case AppErrorKind.permissionDenied:
        return l10n.errorPermissionDenied;
      case AppErrorKind.cameraUnavailable:
        return l10n.errorCameraUnavailable;
      case AppErrorKind.unreadableFile:
        return l10n.errorUnreadableFile;
      case AppErrorKind.analysisFailed:
        return l10n.errorAnalysisFailed;
      case AppErrorKind.pickerFailed:
        return l10n.errorGenericPicker;
      case AppErrorKind.tooDark:
        return l10n.errorTooDark(
          formatDecimal(l10n, exc.metricValue ?? 0, fractionDigits: 1),
          formatDecimal(l10n, exc.threshold ?? 25, fractionDigits: 1),
        );
      case AppErrorKind.tooBlurry:
        return l10n.errorTooBlurry(
          formatDecimal(l10n, exc.metricValue ?? 0, fractionDigits: 1),
          formatDecimal(l10n, exc.threshold ?? 45, fractionDigits: 1),
        );
      case AppErrorKind.paperTooDark:
        return l10n.errorPaperTooDark(
          formatDecimal(l10n, exc.metricValue ?? 0, fractionDigits: 1),
          formatDecimal(l10n, exc.threshold ?? 55, fractionDigits: 1),
        );
      case AppErrorKind.paperTooBlurry:
        return l10n.errorPaperTooBlurry(
          formatDecimal(l10n, exc.metricValue ?? 0, fractionDigits: 4),
          formatDecimal(l10n, exc.threshold ?? 0.03, fractionDigits: 4),
        );
      case AppErrorKind.paperNotFound:
        return l10n.errorPaperNotFound;
      case AppErrorKind.paperTooSmall:
        return l10n.errorPaperTooSmall(
          formatInteger(l10n, (exc.metricValue ?? 0).round()),
          formatInteger(l10n, (exc.threshold ?? 15000).round()),
        );
    }
  }
}
