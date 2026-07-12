import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../../../core/constants/asset_paths.dart';
import '../../../../core/errors/app_exception.dart';
import 'letter_analysis_data_source.dart';

/// Loads a seed letter's text by asset path. Injected so tests can read from
/// the file system without a Flutter binding.
typedef SeedLetterLoader = Future<String> Function(String assetPath);

/// Deterministic stand-in for the analyze-letter Edge Function, driven by
/// the calibration seed set. It emits the same wire-format JSON the real
/// engine returns, so the repository exercises the identical parse/validate
/// path against mock and real backends.
///
/// Behavioral rules it deliberately reproduces:
/// - A letter with no deadline gets NO deadline field — nothing is invented.
/// - A partially illegible value is emitted with low confidence and a
///   snippet describing the obscured region, so the UI can say "please
///   check this yourself" instead of guessing.
/// - High-stakes letters always set professional_consultation_recommended.
///
/// Limitation (mock only): explanation text is English templates regardless
/// of the requested explanation language; the language is still threaded
/// through the contract so the architecture keeps the two languages apart.
class MockLetterEngine implements LetterAnalysisDataSource {
  MockLetterEngine({SeedLetterLoader? loader})
    : _loader = loader ?? rootBundle.loadString;

  final SeedLetterLoader _loader;

  /// Confidence assigned to clearly legible extractions.
  static const _highConfidence = 0.95;

  /// Confidence assigned to partially illegible extractions — below the
  /// domain's lowConfidenceThreshold so disclosure is mandatory.
  static const _lowConfidence = 0.35;

  @override
  Future<String> analyzeLetter({
    required String letterId,
    required String explanationLanguage,
  }) async {
    final String raw;
    try {
      raw = await _loader('${AssetPaths.mockLettersDir}/$letterId.json');
    } catch (e) {
      throw AppException('unknown seed letter "$letterId"', cause: e);
    }

    final seed = jsonDecode(raw) as Map<String, dynamic>;
    final expected = seed['expected'] as Map<String, dynamic>;
    final lowConfidence = expected['low_confidence_expected'] == true;
    final category = expected['category'] as String;
    final tier = expected['urgency_tier'] as String;
    final consult = expected['professional_consultation_recommended'] == true;

    final fields = <Map<String, dynamic>>[];
    _addField(
      fields,
      type: 'deadline',
      value: expected['deadline'] as String?,
      snippet: expected['deadline_snippet'] as String?,
      lowConfidence: lowConfidence,
    );
    _addField(
      fields,
      type: 'amount',
      value: expected['amount'] as String?,
      snippet: expected['amount_snippet'] as String?,
      lowConfidence: lowConfidence,
    );

    final response = {
      'original_language': seed['original_language'],
      'issuing_body': expected['issuing_body'],
      'reference_number': expected['reference_number'],
      'category': category,
      'urgency_tier': tier,
      'verdict_summary': _verdict(tier, lowConfidence),
      'full_explanation': _explanation(category, tier, lowConfidence),
      'extracted_fields': fields,
      'consequence_if_ignored': _consequence(category, tier),
      'action_checklist': _checklist(tier, consult, lowConfidence),
      'professional_consultation_recommended': consult,
    };

    // Fence-wrapped like real model output often is, so fence stripping is
    // exercised on every mock call.
    return '```json\n${jsonEncode(response)}\n```';
  }

  /// Adds one extracted field, reproducing the engine's honesty rules:
  /// nothing is emitted when the letter contains no such value, and a
  /// snippet without a confident value becomes a low-confidence field, never
  /// a definite one.
  void _addField(
    List<Map<String, dynamic>> fields, {
    required String type,
    required String? value,
    required String? snippet,
    required bool lowConfidence,
  }) {
    if (snippet == null) return;
    if (value == null && !lowConfidence) return;

    fields.add({
      'field_type': type,
      'value': value ?? 'could not be read confidently from the letter',
      'source_snippet': snippet,
      'confidence': (value == null || lowConfidence)
          ? _lowConfidence
          : _highConfidence,
    });
  }

  String _verdict(String tier, bool lowConfidence) {
    if (lowConfidence) {
      return 'We could not read parts of this letter clearly, so please '
          'double-check the details below against the original.';
    }
    return switch (tier) {
      'routine' =>
        'Good news: this letter is routine and needs no action from you.',
      'action_needed' =>
        'Nothing alarming, but this letter does ask you to do one thing — '
            'there is a date to keep in mind.',
      _ =>
        'This letter is important and time-sensitive; please act on it soon. '
            'You can handle it — here is exactly what to do.',
    };
  }

  String _explanation(String category, String tier, bool lowConfidence) {
    final buffer = StringBuffer('This is a $category letter. ');
    buffer.write(switch (tier) {
      'routine' =>
        'It is informational: nothing is required from you, and '
            'ignoring it has no consequence. Keep it with your records.',
      'action_needed' =>
        'It asks you to take one specific action before the '
            'date shown. Completing it on time closes the matter.',
      _ =>
        'It requires prompt attention: the sender expects a response or '
            'payment, and the deadline shown is firm.',
    });
    if (lowConfidence) {
      buffer.write(
        ' Some parts of the letter were hard to read in the image, so we '
        'have marked those values as unconfirmed — please check them '
        'against the original letter yourself.',
      );
    }
    return buffer.toString();
  }

  String? _consequence(String category, String tier) {
    if (tier == 'routine') return null;
    return switch (category) {
      'tax' =>
        'If you do nothing, the tax office may decide without this '
            'information, which could raise your bill.',
      'fine' =>
        'If unpaid by the deadline, the amount may increase and be '
            'pursued as a debt.',
      'visa_immigration' =>
        'If the requested items are not received in '
            'time, a decision may be made on your file as it stands, which '
            'could include refusal.',
      'debt_collection' =>
        'If you do not respond, the sender may start a '
            'court process, which can add costs.',
      'legal_court' =>
        'If you do not respond or attend, the court may '
            'decide the matter in your absence.',
      'bank' =>
        'If you do not provide what was asked, some account '
            'services may be temporarily restricted.',
      'school' =>
        'If the form is not returned in time, your child may not '
            'be able to take part.',
      'insurance' =>
        'If the documents are not received, the claim may be '
            'closed unprocessed.',
      _ =>
        'If you do nothing, the sender may proceed without your input, '
            'such as pausing a service or payment until you respond.',
    };
  }

  List<String> _checklist(String tier, bool consult, bool lowConfidence) {
    final steps = <String>[];
    if (lowConfidence) {
      steps.add(
        'Check the unconfirmed values against the original letter — we '
        'could not read them with confidence.',
      );
    }
    switch (tier) {
      case 'routine':
        steps.add('Keep the letter with your records.');
      case 'action_needed':
        steps
          ..add('Gather what the letter asks for.')
          ..add(
            'Send it before the deadline shown, using the contact '
            'details in the letter.',
          )
          ..add('Keep proof that you responded.');
      default:
        steps
          ..add('Do not ignore this letter.')
          ..add('Respond before the deadline shown.')
          ..add('Keep copies of everything you send.');
    }
    if (consult) {
      steps.add(
        'Because this is a high-stakes matter, consider consulting a '
        'qualified professional before responding.',
      );
    }
    return steps;
  }
}
