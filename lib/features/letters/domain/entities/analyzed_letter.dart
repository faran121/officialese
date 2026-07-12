import 'letter_analysis.dart';
import 'letter_upload.dart';

/// One letter the user has had analyzed: the upload it came from (retained
/// so the explanation can be re-run in another language without
/// re-uploading) and the resulting analysis.
class AnalyzedLetter {
  const AnalyzedLetter({
    required this.id,
    required this.upload,
    required this.analysis,
    required this.analyzedAt,
  });

  /// Locally unique id for list keys and lookups.
  final String id;
  final LetterUpload upload;
  final LetterAnalysis analysis;
  final DateTime analyzedAt;
}
