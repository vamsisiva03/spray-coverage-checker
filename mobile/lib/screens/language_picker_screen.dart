import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/supported_locales.dart';
import '../services/speech_service.dart';
import '../theme/app_theme.dart';
import '../widgets/big_action_button.dart';

/// Displays each supported language in its own script with an offline voice
/// sample button for each language (strictly in that language — never falling
/// back silently to another language).
class LanguagePickerScreen extends StatefulWidget {
  const LanguagePickerScreen({
    required this.onLocaleSelected,
    required this.speechService,
    this.initialLocale,
    this.isFirstLaunch = false,
    super.key,
  });

  final Future<void> Function(Locale locale) onLocaleSelected;
  final SpeechService speechService;
  final Locale? initialLocale;
  final bool isFirstLaunch;

  @override
  State<LanguagePickerScreen> createState() => _LanguagePickerScreenState();
}

class _LanguagePickerScreenState extends State<LanguagePickerScreen>
    with WidgetsBindingObserver {
  late Locale _selected;
  bool _saving = false;
  String? _voiceNotice;
  bool _voiceMissing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selected = widget.initialLocale ?? kSupportedAppLanguages.first.locale;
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

  Future<void> _speakSample(AppLanguage language) async {
    final l10n = AppLocalizations.of(context);
    final sample = lookupAppLocalizations(language.locale).speechLanguageSample;
    setState(() {
      _voiceNotice = null;
      _voiceMissing = false;
    });
    final res = await widget.speechService.speak(sample, language.locale);
    if (!mounted) {
      return;
    }
    if (res.status == SpeakResultStatus.voiceUnavailable) {
      setState(() {
        _voiceMissing = true;
        _voiceNotice = l10n.voiceUnavailableMessage(language.nativeName);
      });
    } else if (res.status == SpeakResultStatus.failed) {
      setState(() {
        _voiceMissing = false;
        _voiceNotice = l10n.voiceErrorMessage;
      });
    }
  }

  Future<void> _confirm() async {
    if (_saving) {
      return;
    }
    await widget.speechService.stop();
    setState(() => _saving = true);
    await widget.onLocaleSelected(_selected);
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (!widget.isFirstLaunch) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.chooseLanguageTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            Text(
              l10n.chooseLanguageSubtitle,
              style: textTheme.bodyLarge?.copyWith(color: AppTheme.textMuted),
            ),
            if (_voiceNotice != null) ...<Widget>[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _voiceMissing
                      ? AppTheme.warningAmberLight
                      : AppTheme.errorBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _voiceMissing ? AppTheme.warningBorder : AppTheme.errorRed,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      _voiceMissing ? Icons.warning_amber_rounded : Icons.error_outline,
                      color: _voiceMissing ? AppTheme.warningBorder : AppTheme.errorRed,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (_voiceMissing)
                            Text(
                              l10n.voiceUnavailableTitle,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textDark,
                              ),
                            ),
                          Text(
                            _voiceNotice!,
                            style: const TextStyle(fontSize: 14, color: AppTheme.textDark),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            for (final lang in kSupportedAppLanguages)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _LanguageTile(
                  language: lang,
                  isSelected: _selected.languageCode == lang.code,
                  speakerTooltip: l10n.playLanguageSample(lang.nativeName),
                  onTap: () => setState(() => _selected = lang.locale),
                  onSpeak: () => _speakSample(lang),
                ),
              ),
            const SizedBox(height: 16),
            BigActionButton(
              label: l10n.continueLabel,
              icon: Icons.check_circle_outline,
              onPressed: _saving ? null : _confirm,
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
    required this.language,
    required this.isSelected,
    required this.speakerTooltip,
    required this.onTap,
    required this.onSpeak,
  });

  final AppLanguage language;
  final bool isSelected;
  final String speakerTooltip;
  final VoidCallback onTap;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? const Color(0xFFE3EEF9) : AppTheme.surfaceWhite,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppTheme.primaryButtonHeight),
          padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppTheme.primaryBlue : AppTheme.borderColor,
              width: isSelected ? 2.5 : 1.2,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: isSelected ? AppTheme.primaryBlue : AppTheme.textMuted,
                size: 28,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  language.nativeName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: speakerTooltip,
                child: IconButton(
                  constraints: const BoxConstraints(
                    minWidth: AppTheme.minTouchTarget,
                    minHeight: AppTheme.minTouchTarget,
                  ),
                  icon: const Icon(
                    Icons.volume_up,
                    color: AppTheme.primaryBlue,
                    size: 26,
                  ),
                  tooltip: speakerTooltip,
                  onPressed: onSpeak,
                ),
              ),
              if (isSelected)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(
                    Icons.check,
                    color: AppTheme.primaryBlue,
                    size: 24,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
