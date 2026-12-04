import 'package:digital_library/models/book.dart';
import 'package:digital_library/models/book_suggestion.dart';
import 'package:digital_library/models/loan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a book without availability data uses its copies', () {
    final book = Book.fromJson({
      'id': 1,
      'title': 'The Hobbit',
      'author': 'J.R.R. Tolkien',
      'copies': 3,
    });

    expect(book.availableCopies, 3);
    expect(book.isAvailable, isTrue);
  });

  test('a loan reads its status, dates and book', () {
    final loan = Loan.fromJson({
      'id': 7,
      'userId': 2,
      'bookId': 1,
      'status': 'approved',
      'createdAt': '2026-12-04T10:00:00.000+00:00',
      'dueAt': '2026-12-18T10:00:00.000+00:00',
      'returnedAt': null,
      'book': {
        'id': 1,
        'title': 'The Hobbit',
        'author': 'J.R.R. Tolkien',
        'copies': 3,
      },
    });

    expect(loan.status, LoanStatus.approved);
    expect(loan.dueAt, isNotNull);
    expect(loan.returnedAt, isNull);
    expect(loan.book?.title, 'The Hobbit');
  });

  test('an unknown status falls back to pending', () {
    expect(LoanStatus.parse('archived'), LoanStatus.pending);
  });

  test('a search result knows whether the library owns it', () {
    final owned = ExternalBook.fromJson({
      'key': '/works/OL27482W',
      'title': 'The Hobbit',
      'author': 'J.R.R. Tolkien',
      'bookId': 1,
      'availableCopies': 2,
      'suggestedByMe': false,
    });
    final missing = ExternalBook.fromJson({
      'key': '/works/OL893414W',
      'title': 'Dune',
      'author': 'Frank Herbert',
      'bookId': null,
      'suggestedByMe': true,
    });

    expect(owned.isInLibrary, isTrue);
    expect(missing.isInLibrary, isFalse);
    expect(missing.suggestedByMe, isTrue);
  });

  test('a suggestion exposes the work id used in URLs', () {
    final suggestion = BookSuggestion.fromJson({
      'key': '/works/OL893414W',
      'title': 'Dune',
      'author': 'Frank Herbert',
      'requests': 2,
      'requestedBy': ['Sofía Ramírez', 'Diego Herrera'],
      'lastRequestedAt': '2026-12-04T20:00:00.000+00:00',
    });

    expect(suggestion.workId, 'OL893414W');
    expect(suggestion.requestedBy, hasLength(2));
  });
}
