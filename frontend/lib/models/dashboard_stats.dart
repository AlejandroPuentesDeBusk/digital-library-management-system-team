import 'loan.dart';

class DashboardStats {
  const DashboardStats({
    required this.books,
    required this.totalCopies,
    required this.availableCopies,
    required this.students,
    required this.admins,
    required this.pendingSuggestions,
    required this.loans,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    final loans = (json['loans'] as Map<String, dynamic>?) ?? {};
    return DashboardStats(
      books: json['books'] as int,
      totalCopies: json['totalCopies'] as int,
      availableCopies: json['availableCopies'] as int,
      students: json['students'] as int,
      admins: json['admins'] as int,
      pendingSuggestions: (json['pendingSuggestions'] as int?) ?? 0,
      loans: {
        for (final status in LoanStatus.values)
          status: (loans[status.name] as int?) ?? 0,
      },
    );
  }

  final int books;
  final int totalCopies;
  final int availableCopies;
  final int students;
  final int admins;

  /// Distinct books students asked the library to add.
  final int pendingSuggestions;
  final Map<LoanStatus, int> loans;
}
