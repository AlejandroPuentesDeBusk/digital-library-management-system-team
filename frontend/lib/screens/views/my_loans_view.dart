import 'package:material_ui/material_ui.dart';

import '../../models/loan.dart';
import '../../services/library_repository.dart';
import '../../widgets/async_content.dart';
import '../../widgets/loan_tile.dart';

/// The signed-in student's own loan history.
class MyLoansView extends StatefulWidget {
  const MyLoansView({super.key, required this.repository});

  final LibraryRepository repository;

  @override
  State<MyLoansView> createState() => _MyLoansViewState();
}

class _MyLoansViewState extends State<MyLoansView> {
  late Future<List<Loan>> _loans = widget.repository.fetchMyLoans();

  void _reload() => setState(() => _loans = widget.repository.fetchMyLoans());

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: AsyncContent<List<Loan>>(
        future: _loans,
        onRetry: _reload,
        isEmpty: (loans) => loans.isEmpty,
        emptyIcon: Icons.bookmark_outline,
        emptyMessage: 'You have not requested any books yet',
        builder: (context, loans) => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: loans.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) => LoanTile(loan: loans[index]),
        ),
      ),
    );
  }
}
