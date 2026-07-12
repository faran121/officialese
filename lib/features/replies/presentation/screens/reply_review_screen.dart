import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failure.dart';
import '../../../letters/domain/entities/analyzed_letter.dart';
import '../../domain/entities/drafted_reply.dart';
import '../controllers/reply_controller.dart';

/// Reply review: pick an intent, see the draft in the letter's original
/// language, edit it, then send it yourself. The app never sends anything —
/// the only actions are copy, open your mail app, or (implicitly) type it
/// out. A clear "you send this" pattern throughout.
class ReplyReviewScreen extends ConsumerStatefulWidget {
  const ReplyReviewScreen({required this.letter, super.key});

  /// The letter being replied to. Null only if the screen is reached without
  /// a current letter (e.g. a stale deep link), which shows a hint.
  final AnalyzedLetter? letter;

  @override
  ConsumerState<ReplyReviewScreen> createState() => _ReplyReviewScreenState();
}

class _ReplyReviewScreenState extends ConsumerState<ReplyReviewScreen> {
  final _editController = TextEditingController();
  ReplyIntent? _intent;
  String? _loadedForContent;

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final letter = widget.letter;
    if (letter == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Draft a reply')),
        body: const _Hint(),
      );
    }
    final reply = ref.watch(replyControllerProvider);

    // Load a freshly-drafted reply into the editable field once.
    final drafted = reply?.value;
    if (drafted != null && drafted.content != _loadedForContent) {
      _loadedForContent = drafted.content;
      _editController.text = drafted.content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Draft a reply')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _IntentPicker(
            selected: _intent,
            onSelected: (intent) {
              setState(() => _intent = intent);
              ref
                  .read(replyControllerProvider.notifier)
                  .draft(letter: letter, intent: intent);
            },
          ),
          const SizedBox(height: 16),
          switch (reply) {
            null => const _Hint(),
            AsyncValue(isLoading: true) => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            AsyncValue(:final error?) => _ErrorBody(error: error),
            AsyncValue(:final value?) => _DraftBody(
              reply: value,
              editController: _editController,
              onSentByUser: () =>
                  ref.read(replyControllerProvider.notifier).markSentByUser(),
            ),
            _ => const _Hint(),
          },
        ],
      ),
    );
  }
}

class _IntentPicker extends StatelessWidget {
  const _IntentPicker({required this.selected, required this.onSelected});

  final ReplyIntent? selected;
  final ValueChanged<ReplyIntent> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What do you want to say?',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final intent in ReplyIntent.values)
              ChoiceChip(
                label: Text(intent.label),
                selected: selected == intent,
                onSelected: (_) => onSelected(intent),
              ),
          ],
        ),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Text(
        'Choose what you want to say and we will draft a factual reply in the '
        "letter's own language, for you to review and send yourself.",
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Theme.of(context).colorScheme.mutedSurface(160),
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final message = switch (error) {
      final Failure failure => failure.message,
      _ =>
        "We couldn't draft this reply. Please write your reply manually or "
            'ask someone you trust for help.',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyLarge,
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _DraftBody extends StatelessWidget {
  const _DraftBody({
    required this.reply,
    required this.editController,
    required this.onSentByUser,
  });

  final DraftedReply reply;
  final TextEditingController editController;
  final VoidCallback onSentByUser;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final languageName =
        AppConstants.explanationLanguageNames[reply.replyLanguage] ??
        reply.replyLanguage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.translate, size: 16, color: cs.mutedSurface(180)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Written in $languageName — the letter\'s own language, so the '
                'sender can read it.',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: cs.mutedSurface(170)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: editController,
          maxLines: null,
          minLines: 8,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            helperText: 'Edit freely, then add anything in [brackets].',
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: cs.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: cs.onSecondaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'You send this yourself. Officialese never sends anything on '
                  'your behalf.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: editController.text),
                  );
                  onSentByUser();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Reply copied')),
                    );
                  }
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: () async {
                  final uri = Uri(
                    scheme: 'mailto',
                    query: 'body=${Uri.encodeComponent(editController.text)}',
                  );
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri);
                    onSentByUser();
                  } else if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'No mail app found. Copy the reply instead.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.mail_outline),
                label: const Text('Open mail'),
              ),
            ),
          ],
        ),
        if (reply.status == DraftedReplyStatus.sentByUser) ...[
          const SizedBox(height: 12),
          Text(
            'Ready for you to send.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: cs.primary),
          ),
        ],
      ],
    );
  }
}
