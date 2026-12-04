/// A book in the local catalog (the inventory lives in MySQL).
class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.copies,
    required this.availableCopies,
    this.externalKey,
    this.coverUrl,
  });

  factory Book.fromJson(Map<String, dynamic> json) {
    final copies = json['copies'] as int;
    return Book(
      id: json['id'] as int,
      title: json['title'] as String,
      author: json['author'] as String,
      externalKey: json['externalKey'] as String?,
      coverUrl: json['coverUrl'] as String?,
      copies: copies,
      availableCopies: (json['availableCopies'] as int?) ?? copies,
    );
  }

  final int id;
  final String title;
  final String author;
  final String? externalKey;
  final String? coverUrl;
  final int copies;
  final int availableCopies;

  bool get isAvailable => availableCopies > 0;
}

/// Search result from Open Library: metadata only, not inventory.
class ExternalBook {
  const ExternalBook({
    required this.key,
    required this.title,
    required this.author,
    this.coverUrl,
    this.bookId,
    this.availableCopies,
    this.suggestedByMe = false,
  });

  factory ExternalBook.fromJson(Map<String, dynamic> json) => ExternalBook(
    key: json['key'] as String,
    title: json['title'] as String,
    author: json['author'] as String,
    coverUrl: json['coverUrl'] as String?,
    bookId: json['bookId'] as int?,
    availableCopies: json['availableCopies'] as int?,
    suggestedByMe: (json['suggestedByMe'] as bool?) ?? false,
  );

  final String key;
  final String title;
  final String author;
  final String? coverUrl;

  /// Local catalog id when the library already owns this work.
  final int? bookId;
  final int? availableCopies;

  /// True when the signed-in student already asked the library to add it.
  final bool suggestedByMe;

  bool get isInLibrary => bookId != null;
}
