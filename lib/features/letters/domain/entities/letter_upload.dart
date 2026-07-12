enum LetterSource {
  camera('camera'),
  fileUpload('file_upload'),
  shareSheet('share_sheet');

  const LetterSource(this.wireName);

  final String wireName;
}

/// A letter handed to the app for analysis, before anything is known about
/// its content. [id] identifies the document: for the mock engine it is a
/// seed-letter id; for the real backend it is the storage path of the
/// uploaded original.
class LetterUpload {
  const LetterUpload({required this.id, required this.source});

  final String id;
  final LetterSource source;
}
