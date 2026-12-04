import '../core/formatters.dart';

/// Pending student requests for one Open Library work (administrator view).
class BookSuggestion {
  const BookSuggestion({
    required this.key,
    required this.title,
    required this.author,
    required this.requests,
    required this.requestedBy,
    this.coverUrl,
    this.lastRequestedAt,
  });

  factory BookSuggestion.fromJson(Map<String, dynamic> json) => BookSuggestion(
    key: json['key'] as String,
    title: json['title'] as String,
    author: json['author'] as String,
    coverUrl: json['coverUrl'] as String?,
    requests: json['requests'] as int,
    requestedBy: (json['requestedBy'] as List<dynamic>? ?? [])
        .map((name) => name.toString())
        .toList(),
    lastRequestedAt: parseDate(json['lastRequestedAt']),
  );

  /// Open Library work key, for example "/works/OL893414W".
  final String key;
  final String title;
  final String author;
  final String? coverUrl;

  /// How many students asked for this book.
  final int requests;
  final List<String> requestedBy;
  final DateTime? lastRequestedAt;

  /// The "OL893414W" part of the key, used in URLs.
  String get workId => key.split('/').last;
}
