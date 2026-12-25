import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import 'big_action_button.dart';

/// High-contrast error card with a large Retry button.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    required this.message,
    required this.onRetry,
    this.title = AppStrings.errorTitle,
    this.retryLabel = AppStrings.retry,
    this.secondaryLabel,
    this.onSecondary,
    super.key,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;
  final String retryLabel;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.errorBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.errorRed, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.error_outline, color: AppTheme.errorRed, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.errorRed,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(
              fontSize: 16,
              color: AppTheme.textDark,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          BigActionButton(
            label: retryLabel,
            icon: Icons.refresh,
            onPressed: onRetry,
          ),
          if (secondaryLabel != null && onSecondary != null) ...<Widget>[
            const SizedBox(height: 10),
            BigActionButton(
              label: secondaryLabel!,
              icon: Icons.arrow_back,
              isPrimary: false,
              onPressed: onSecondary,
            ),
          ],
        ],
      ),
    );
  }
}
