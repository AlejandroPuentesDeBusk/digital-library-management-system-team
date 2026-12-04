import '../core/formatters.dart';
import 'app_user.dart';
import 'book.dart';

enum LoanStatus {
  pending('Pending'),
  approved('On loan'),
  rejected('Rejected'),
  returned('Returned');

  const LoanStatus(this.label);

  final String label;

  static LoanStatus parse(String value) => values.firstWhere(
    (status) => status.name == value,
    orElse: () => pending,
  );
}

class Loan {
  const Loan({
    required this.id,
    required this.userId,
    required this.bookId,
    required this.status,
    this.createdAt,
    this.dueAt,
    this.returnedAt,
    this.book,
    this.user,
  });

  factory Loan.fromJson(Map<String, dynamic> json) {
    final book = json['book'];
    final user = json['user'];
    return Loan(
      id: json['id'] as int,
      userId: json['userId'] as int,
      bookId: json['bookId'] as int,
      status: LoanStatus.parse(json['status'] as String),
      createdAt: parseDate(json['createdAt']),
      dueAt: parseDate(json['dueAt']),
      returnedAt: parseDate(json['returnedAt']),
      book: book is Map<String, dynamic> ? Book.fromJson(book) : null,
      user: user is Map<String, dynamic> ? AppUser.fromJson(user) : null,
    );
  }

  final int id;
  final int userId;
  final int bookId;
  final LoanStatus status;
  final DateTime? createdAt;
  final DateTime? dueAt;
  final DateTime? returnedAt;
  final Book? book;
  final AppUser? user;
}
