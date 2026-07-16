class AttachmentValidator {
  static const int _imageLimitBytes = 5 * 1024 * 1024; // 5 MB
  static const int _docLimitBytes = 8 * 1024 * 1024;   // 8 MB

  /// Returns an error string if invalid, null if OK.
  static String? validate(int sizeBytes, String mediaType) {
    if (mediaType == 'image' && sizeBytes > _imageLimitBytes) {
      return 'Image exceeds 5 MB. Please choose a smaller file.';
    }
    if (mediaType == 'doc' && sizeBytes > _docLimitBytes) {
      return 'Document exceeds 8 MB. Please choose a smaller file.';
    }
    return null;
  }
}
