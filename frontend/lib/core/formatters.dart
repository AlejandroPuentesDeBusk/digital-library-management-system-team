/// Formats a date as `2026-12-04` in the device's local time.
String formatDate(DateTime? date) {
  if (date == null) {
    return '—';
  }
  final local = date.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

/// Parses an ISO-8601 string from the API, or returns null.
DateTime? parseDate(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
