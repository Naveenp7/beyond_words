/// String utility extensions.
extension StringExtensions on String {
  /// Capitalizes the first letter of the string.
  String get capitalized {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }

  /// Capitalizes the first letter of each word.
  String get titleCase {
    if (isEmpty) return this;
    return split(' ').map((word) => word.capitalized).join(' ');
  }

  /// Truncates the string to [maxLength] with an optional [ellipsis].
  String truncate(int maxLength, {String ellipsis = '...'}) {
    if (length <= maxLength) return this;
    return '${substring(0, maxLength - ellipsis.length)}$ellipsis';
  }

  /// Returns true if the string is a valid email address.
  bool get isEmail {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(this);
  }

  /// Returns true if the string contains only whitespace.
  bool get isBlank => trim().isEmpty;

  /// Returns true if the string is not blank.
  bool get isNotBlank => !isBlank;

  /// Safely converts to int, returning null on failure.
  int? toIntOrNull() => int.tryParse(this);

  /// Safely converts to double, returning null on failure.
  double? toDoubleOrNull() => double.tryParse(this);
}

/// Nullable String extensions.
extension NullableStringExtensions on String? {
  /// Returns true if the string is null or empty.
  bool get isNullOrEmpty => this == null || this!.isEmpty;

  /// Returns true if the string is null, empty, or whitespace only.
  bool get isNullOrBlank => this == null || this!.isBlank;

  /// Returns the string or a default value if null/empty.
  String orDefault(String defaultValue) =>
      isNullOrEmpty ? defaultValue : this!;
}
