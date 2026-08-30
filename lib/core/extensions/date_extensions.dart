import 'package:intl/intl.dart';

/// DateTime utility extensions.
extension DateExtensions on DateTime {
  /// Formats as 'Jan 15, 2026'.
  String get formattedDate => DateFormat.yMMMd().format(this);

  /// Formats as '2:30 PM'.
  String get formattedTime => DateFormat.jm().format(this);

  /// Formats as 'Jan 15, 2026 2:30 PM'.
  String get formattedDateTime => DateFormat.yMMMd().add_jm().format(this);

  /// Formats as '2026-01-15'.
  String get isoDate => DateFormat('yyyy-MM-dd').format(this);

  /// Returns a human-friendly relative time string.
  ///
  /// Examples: "Just now", "5 minutes ago", "2 hours ago", "Yesterday"
  String get timeAgo {
    final Duration diff = DateTime.now().difference(this);

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) {
      final int mins = diff.inMinutes;
      return '$mins ${mins == 1 ? 'minute' : 'minutes'} ago';
    }
    if (diff.inHours < 24) {
      final int hours = diff.inHours;
      return '$hours ${hours == 1 ? 'hour' : 'hours'} ago';
    }
    if (diff.inDays < 2) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    if (diff.inDays < 30) {
      final int weeks = (diff.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
    }

    return formattedDate;
  }

  /// Returns true if this date is today.
  bool get isToday {
    final DateTime now = DateTime.now();
    return year == now.year && month == now.month && day == now.day;
  }

  /// Returns true if this date is yesterday.
  bool get isYesterday {
    final DateTime yesterday = DateTime.now().subtract(const Duration(days: 1));
    return year == yesterday.year &&
        month == yesterday.month &&
        day == yesterday.day;
  }
}
