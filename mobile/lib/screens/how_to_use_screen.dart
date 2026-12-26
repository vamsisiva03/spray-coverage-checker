import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/localized_messages.dart';
import '../services/speech_service.dart';
import '../theme/app_theme.dart';
import '../widgets/voice_control_bar.dart';

/// Simple numbered outdoor instructions for photographing water-sensitive paper.
class HowToUseScreen extends StatelessWidget {
  const HowToUseScreen({
    required this.speechService,
    super.key,
  });

  final SpeechService speechService;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final steps = <String>[
      l10n.howToUseStep1,
      l10n.howToUseStep2,
      l10n.howToUseStep3,
      l10n.howToUseStep4,
      l10n.howToUseStep5,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.howToUseTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            Text(l10n.howToUseIntro, style: textTheme.bodyLarge),
            const SizedBox(height: 14),
            VoiceControlBar(
              speechService: speechService,
              textBuilder: (loc) => loc.speechHowToUseSummary,
            ),
            const SizedBox(height: 18),
            for (int i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppTheme.primaryBlue,
                          child: Text(
                            LocalizedMessages.formatInteger(l10n, i + 1),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(steps[i], style: textTheme.bodyLarge),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.warningAmberLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.warningBorder, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.howToUseTipTitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.howToUseTipBody,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppTheme.textDark,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
