/// Rules for PDF and HTML files shared on the meeting boards.
///
/// File identifiers arrive from other participants and are used to build
/// local file names, so they must never contain path separators, dots or
/// anything else that could point outside the board's own cache folder.
library;

final RegExp _safeBoardFileId = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

/// Whether [id] is safe to use as the base name of a cached board file.
bool isSafeBoardFileId(String? id) =>
    id != null && _safeBoardFileId.hasMatch(id);

/// Largest PDF a participant may share or receive in a meeting.
const int kMaxSharedPdfBytes = 100 * 1024 * 1024;

/// Largest HTML page a participant may share or receive in a meeting.
const int kMaxSharedHtmlBytes = 20 * 1024 * 1024;
