import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../../../core/constants/asset_paths.dart';
import 'mock_letter_engine.dart' show SeedLetterLoader;

/// One entry from the seed manifest, enough for the sample-letter picker to
/// render a meaningful list without loading every letter file.
class SeedLetterInfo {
  const SeedLetterInfo({
    required this.id,
    required this.language,
    required this.category,
    required this.notes,
  });

  final String id;
  final String language;
  final String category;
  final String notes;

  /// Human-readable title derived from the id, e.g.
  /// "tax_missing_document_de" -> "Tax missing document".
  String get title {
    final words = id.split('_');
    // Trailing language suffix duplicates the language chip.
    if (words.length > 1 && words.last.length == 2) words.removeLast();
    final sentence = words.join(' ');
    return sentence[0].toUpperCase() + sentence.substring(1);
  }
}

/// Reads the calibration seed manifest so the app can offer the sample
/// letters as scannable documents while running mock-first.
class SeedLetterCatalog {
  SeedLetterCatalog({SeedLetterLoader? loader})
    : _loader = loader ?? rootBundle.loadString;

  final SeedLetterLoader _loader;

  Future<List<SeedLetterInfo>> load() async {
    final raw = await _loader(AssetPaths.mockLettersManifest);
    final manifest = jsonDecode(raw) as Map<String, dynamic>;
    final entries = (manifest['letters'] as List).cast<Map<String, dynamic>>();
    return entries
        .map(
          (entry) => SeedLetterInfo(
            id: entry['id'] as String,
            language: entry['language'] as String,
            category: entry['category'] as String,
            notes: (entry['notes'] as String?) ?? '',
          ),
        )
        .toList();
  }
}
