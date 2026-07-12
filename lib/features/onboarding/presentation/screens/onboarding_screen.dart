import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../settings/presentation/controllers/settings_controller.dart';

/// Language-first onboarding: the very first interaction picks the
/// explanation language, then three plain slides explain the app, then the
/// user gets started. Completing persists the language + onboarding flag;
/// the router redirect then lands on Home.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  String? _selectedLanguage;
  var _page = 0;

  static const _slides = [
    (
      icon: Icons.document_scanner_outlined,
      title: 'Scan any official letter',
      body:
          'A tax notice, a fine, a bank or visa letter — in any language. '
          'Take a photo or pick a file, and we read it for you.',
    ),
    (
      icon: Icons.spa_outlined,
      title: 'Know instantly if you need to worry',
      body:
          'You first see a calm verdict: routine, action needed, or urgent. '
          'Most official letters are routine.',
    ),
    (
      icon: Icons.fact_check_outlined,
      title: 'Every date, verifiable',
      body:
          'Any deadline we find is shown next to the exact sentence of your '
          'letter it came from — so you never have to just trust us.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _selectedLanguage == null
            ? _LanguagePicker(
                onSelected: (code) => setState(() => _selectedLanguage = code),
              )
            : _buildSlides(context),
      ),
    );
  }

  Widget _buildSlides(BuildContext context) {
    final isLast = _page == _slides.length - 1;
    return Column(
      children: [
        Expanded(
          child: PageView(
            controller: _pageController,
            onPageChanged: (page) => setState(() => _page = page),
            children: [
              for (final slide in _slides)
                _Slide(icon: slide.icon, title: slide.title, body: slide.body),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _page
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (isLast) {
                      // Sign-in arrives with the live backend; completing
                      // locally is the mock-first flow.
                      ref
                          .read(settingsControllerProvider.notifier)
                          .completeOnboarding(
                            explanationLanguage: _selectedLanguage!,
                          );
                    } else {
                      _pageController.nextPage(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                      );
                    }
                  },
                  child: Text(isLast ? 'Get started' : 'Next'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LanguagePicker extends StatelessWidget {
  const _LanguagePicker({required this.onSelected});

  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 48),
          Text(
            'Officialese',
            style: textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            // Every supported language's own word for the choice, so the
            // very first screen is readable before any language is picked.
            'Choose your language · Sprache wählen · اپنی زبان چنیں · '
            'Elige tu idioma · Choisissez votre langue',
            style: textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          Expanded(
            child: ListView(
              children: [
                for (final code in AppConstants.freeExplanationLanguages)
                  Card(
                    child: ListTile(
                      title: Text(
                        AppConstants.explanationLanguageNames[code] ?? code,
                        style: textTheme.titleMedium,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => onSelected(code),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 96, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 32),
          Text(
            title,
            style: textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(body, style: textTheme.bodyLarge, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
