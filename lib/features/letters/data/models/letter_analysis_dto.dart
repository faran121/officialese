import 'dart:convert';

import '../../domain/entities/extracted_field.dart';
import '../../domain/entities/letter_analysis.dart';
import '../../domain/entities/letter_category.dart';
import '../../domain/entities/urgency_tier.dart';

/// Raised when an analyze-letter response violates the contract. The caller
/// retries once with a stricter instruction, then degrades to the cautious
/// "we couldn't fully process this" path — a malformed response is never
/// partially accepted or silently repaired.
class MalformedAnalysisException implements Exception {
  const MalformedAnalysisException(this.reason);

  final String reason;

  @override
  String toString() => 'MalformedAnalysisException: $reason';
}

/// Strips markdown code fences the model may wrap around its JSON.
String stripCodeFences(String raw) {
  var text = raw.trim();
  final fence = RegExp(r'^```[a-zA-Z]*\s*\n([\s\S]*?)\n?```$');
  final match = fence.firstMatch(text);
  if (match != null) {
    text = match.group(1)!.trim();
  }
  return text;
}

/// DTO for the analyze-letter response. `fromModelOutput` / `fromJson` are
/// hand-written rather than generated because the contract needs cross-field
/// validation code generators cannot express — most critically that every
/// deadline/amount carries a non-empty `source_snippet`.
class LetterAnalysisDto {
  const LetterAnalysisDto({
    required this.originalLanguage,
    required this.issuingBody,
    required this.referenceNumber,
    required this.category,
    required this.urgencyTier,
    required this.verdictSummary,
    required this.fullExplanation,
    required this.extractedFields,
    required this.consequenceIfIgnored,
    required this.actionChecklist,
    required this.professionalConsultationRecommended,
  });

  /// Parses raw model output: strips fences, decodes JSON, validates shape.
  factory LetterAnalysisDto.fromModelOutput(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(stripCodeFences(raw));
    } on FormatException catch (e) {
      throw MalformedAnalysisException('response is not valid JSON: $e');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const MalformedAnalysisException('response is not a JSON object');
    }
    return LetterAnalysisDto.fromJson(decoded);
  }

  factory LetterAnalysisDto.fromJson(Map<String, dynamic> json) {
    final categoryName = _requireString(json, 'category');
    final category = LetterCategory.fromWireName(categoryName);
    if (category == null) {
      throw MalformedAnalysisException('unknown category "$categoryName"');
    }

    final tierName = _requireString(json, 'urgency_tier');
    final tier = UrgencyTier.fromWireName(tierName);
    if (tier == null) {
      throw MalformedAnalysisException('unknown urgency_tier "$tierName"');
    }

    final rawFields = json['extracted_fields'];
    if (rawFields is! List) {
      throw const MalformedAnalysisException('extracted_fields must be a list');
    }
    final fields = rawFields.map(ExtractedFieldDto.fromJson).toList();

    final rawChecklist = json['action_checklist'];
    if (rawChecklist is! List || rawChecklist.any((e) => e is! String)) {
      throw const MalformedAnalysisException(
        'action_checklist must be a list of strings',
      );
    }

    final consultation = json['professional_consultation_recommended'];
    if (consultation is! bool) {
      throw const MalformedAnalysisException(
        'professional_consultation_recommended must be a boolean',
      );
    }

    return LetterAnalysisDto(
      originalLanguage: _requireString(json, 'original_language'),
      issuingBody: _requireString(json, 'issuing_body'),
      referenceNumber: _optionalString(json, 'reference_number'),
      category: category,
      urgencyTier: tier,
      verdictSummary: _requireString(json, 'verdict_summary'),
      fullExplanation: _requireString(json, 'full_explanation'),
      extractedFields: fields,
      consequenceIfIgnored: _optionalString(json, 'consequence_if_ignored'),
      actionChecklist: rawChecklist.cast<String>(),
      professionalConsultationRecommended: consultation,
    );
  }

  final String originalLanguage;
  final String issuingBody;
  final String? referenceNumber;
  final LetterCategory category;
  final UrgencyTier urgencyTier;
  final String verdictSummary;
  final String fullExplanation;
  final List<ExtractedFieldDto> extractedFields;
  final String? consequenceIfIgnored;
  final List<String> actionChecklist;
  final bool professionalConsultationRecommended;

  LetterAnalysis toEntity({required String explanationLanguage}) {
    return LetterAnalysis(
      originalLanguage: originalLanguage,
      explanationLanguage: explanationLanguage,
      issuingBody: issuingBody,
      referenceNumber: referenceNumber,
      category: category,
      urgencyTier: urgencyTier,
      verdictSummary: verdictSummary,
      fullExplanation: fullExplanation,
      extractedFields: extractedFields.map((f) => f.toEntity()).toList(),
      consequenceIfIgnored: consequenceIfIgnored,
      actionChecklist: List.unmodifiable(actionChecklist),
      professionalConsultationRecommended: professionalConsultationRecommended,
    );
  }
}

class ExtractedFieldDto {
  const ExtractedFieldDto({
    required this.fieldType,
    required this.value,
    required this.sourceSnippet,
    required this.confidence,
  });

  factory ExtractedFieldDto.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const MalformedAnalysisException(
        'extracted field must be a JSON object',
      );
    }

    final typeName = _requireString(json, 'field_type');
    final type = ExtractedFieldType.fromWireName(typeName);
    if (type == null) {
      throw MalformedAnalysisException('unknown field_type "$typeName"');
    }

    // The core safety rule: a deadline or amount without the exact
    // original-language snippet it came from is unverifiable by the user and
    // makes the WHOLE response malformed — never accepted, never repaired.
    final snippet = json['source_snippet'];
    if (snippet is! String || snippet.trim().isEmpty) {
      throw MalformedAnalysisException(
        '${type.wireName} field is missing its source_snippet',
      );
    }

    final confidence = json['confidence'];
    if (confidence is! num || confidence < 0 || confidence > 1) {
      throw MalformedAnalysisException(
        '${type.wireName} field has an invalid confidence '
        '(must be a number in [0, 1])',
      );
    }

    return ExtractedFieldDto(
      fieldType: type,
      value: _requireString(json, 'value'),
      sourceSnippet: snippet,
      confidence: confidence.toDouble(),
    );
  }

  final ExtractedFieldType fieldType;
  final String value;
  final String sourceSnippet;
  final double confidence;

  ExtractedField toEntity() {
    return ExtractedField(
      fieldType: fieldType,
      value: value,
      sourceSnippet: sourceSnippet,
      confidence: confidence,
    );
  }
}

String _requireString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw MalformedAnalysisException('"$key" must be a non-empty string');
  }
  return value;
}

String? _optionalString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw MalformedAnalysisException('"$key" must be a string or null');
  }
  return value;
}
