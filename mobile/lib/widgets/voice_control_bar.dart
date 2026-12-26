import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/supported_locales.dart';
import '../services/speech_service.dart';
import '../theme/app_theme.dart';

/// Reusable outdoor-friendly Listen / Stop / Repeat + Slow voice bar.
///
/// - Never auto-plays: speech starts ONLY when the user taps Listen or Repeat.
/// - Automatically stops audio when leaving the screen (`dispose`) or when the
///   app goes to the background (`WidgetsBindingObserver`).
/// - Shows a clear on-screen notice when the offline voice for the selected
///   language is missing (never silently speaks in another language).
class VoiceControlBar extends StatefulWidget {
  const VoiceControlBar({
    required this.speechService,
    required this.textBuilder,
    this.compact = false,
    super.key,
  });

  final SpeechService speechService;
  final String Function(AppLocalizations l10n) textBuilder;
  final bool compact;

  @override
  State<VoiceControlBar> createState() => _VoiceControlBarState();
}

class _VoiceControlBarState extends State<VoiceControlBar> with WidgetsBindingObserver {
  String? _statusMessage;
  bool _isVoiceMissing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      widget.speechService.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.speechService.stop();
    super.dispose();
  }

  Future<void> _play() async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final text = widget.textBuilder(l10n);

    setState(() {
      _statusMessage = null;
      _isVoiceMissing = false;
    });

    final result = await widget.speechService.speak(text, locale);
    if (!mounted) {
      return;
    }

    if (result.status == SpeakResultStatus.voiceUnavailable) {
      final langName = appLanguageForCode(locale.languageCode).nativeName;
      setState(() {
        _isVoiceMissing = true;
        _statusMessage = l10n.voiceUnavailableMessage(langName);
      });
    } else if (result.status == SpeakResultStatus.failed) {
      setState(() {
        _isVoiceMissing = false;
        _statusMessage = l10n.voiceErrorMessage;
      });
    }
  }

  Future<void> _stop() async {
    await widget.speechService.stop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final talkBackOn = MediaQuery.of(context).accessibleNavigation;

    return Card(
      color: const Color(0xFFEFF6FF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.primaryBlue, width: 1.5),
      ),
      child: Padding(
        padding: EdgeInsets.all(widget.compact ? 10 : 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (talkBackOn) ...<Widget>[
              Text(
                l10n.talkBackActiveNote,
                style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 8),
            ],
            ValueListenableBuilder<bool>(
              valueListenable: widget.speechService.isSpeakingListenable,
              builder: (context, isSpeaking, _) {
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: <Widget>[
                    Semantics(
                      button: true,
                      label: l10n.listen,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(112, AppTheme.minTouchTarget),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        onPressed: _play,
                        icon: const Icon(Icons.volume_up, size: 22),
                        label: Text(l10n.listen),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: l10n.stopListening,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(96, AppTheme.minTouchTarget),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        onPressed: isSpeaking ? _stop : null,
                        icon: const Icon(Icons.stop, size: 22),
                        label: Text(l10n.stopListening),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: l10n.repeatAudio,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(112, AppTheme.minTouchTarget),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        onPressed: _play,
                        icon: const Icon(Icons.replay, size: 22),
                        label: Text(l10n.repeatAudio),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<bool>(
              valueListenable: widget.speechService.slowSpeechListenable,
              builder: (context, isSlow, _) {
                return Center(
                  child: Semantics(
                    toggled: isSlow,
                    label: l10n.slowSpeech,
                    child: FilterChip(
                      avatar: const Icon(Icons.speed, size: 20),
                      label: Text(l10n.slowSpeech),
                      selected: isSlow,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: (value) => widget.speechService.setSlowSpeech(value),
                    ),
                  ),
                );
              },
            ),
            if (_statusMessage != null) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _isVoiceMissing ? AppTheme.warningAmberLight : AppTheme.errorBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _isVoiceMissing ? AppTheme.warningBorder : AppTheme.errorRed,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      _isVoiceMissing ? Icons.warning_amber_rounded : Icons.error_outline,
                      color: _isVoiceMissing ? AppTheme.warningBorder : AppTheme.errorRed,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (_isVoiceMissing)
                            Text(
                              l10n.voiceUnavailableTitle,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textDark,
                              ),
                            ),
                          Text(
                            _statusMessage!,
                            style: const TextStyle(fontSize: 14, color: AppTheme.textDark),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
