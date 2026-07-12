/// Boundary to the understanding engine's transport. Returns the engine's
/// raw response text (the model's JSON, possibly fence-wrapped) for the
/// caller to parse and validate — validation lives in one place, the DTO.
abstract interface class LetterAnalysisDataSource {
  Future<String> analyzeLetter({
    required String letterId,
    required String explanationLanguage,
  });
}
