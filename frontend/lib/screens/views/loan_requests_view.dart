import 'package:material_ui/material_ui.dart';

import '../../models/loan.dart';
import '../../services/library_repository.dart';
import '../../widgets/async_content.dart';
import '../../widgets/feedback.dart';
import '../../widgets/loan_tile.dart';

/// Administrator view: approve, reject and register returns.
class LoanRequestsView extends StatefulWidget {
  const LoanRequestsView({super.key, required this.repository});

  final LibraryRepository repository;

  @override
  State<LoanRequestsView> createState() => _LoanRequestsViewState();
}

class _LoanRequestsViewState extends State<LoanRequestsView> {
  late Future<List<Loan>> _loans = widget.repository.fetchAllLoans();
  LoanStatus? _statusFilter = LoanStatus.pending;
  int? _busyLoanId;

  void _reload() => setState(() => _loans = widget.repository.fetchAllLoans());

  Future<void> _run(
    Loan loan,
    Future<void> Function() action,
    String done,
  ) async {
    setState(() => _busyLoanId = loan.id);
    try {
      await action();
      if (mounted) {
        showFeedback(context, done);
        _reload();
      }
    } catch (error) {
      if (mounted) {
        showFeedback(context, error.toString(), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _busyLoanId = null);
      }
    }
  }

  List<Widget> _actionsFor(Loan loan) {
    final isBusy = _busyLoanId == loan.id;
    final title = loan.book?.title ?? 'the book';
    return switch (loan.status) {
      LoanStatus.pending => [
        FilledButton.icon(
          onPressed: isBusy
              ? null
              : () => _run(
                  loan,
                  () => widget.repository.approveLoan(loan.id),
                  'Loan approved: $title',
                ),
          icon: const Icon(Icons.check, size: 18),
          label: const Text('Approve'),
        ),
        OutlinedButton.icon(
          onPressed: isBusy
              ? null
              : () => _run(
                  loan,
                  () => widget.repository.rejectLoan(loan.id),
                  'Loan rejected',
                ),
          icon: const Icon(Icons.close, size: 18),
          label: const Text('Reject'),
        ),
      ],
      LoanStatus.approved => [
        FilledButton.tonalIcon(
          onPressed: isBusy
              ? null
              : () => _run(
                  loan,
                  () => widget.repository.registerReturn(loan.id),
                  'Return registered: $title',
                ),
          icon: const Icon(Icons.assignment_return_outlined, size: 18),
          label: const Text('Register return'),
        ),
      ],
      LoanStatus.rejected || LoanStatus.returned => const [],
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              for (final status in <LoanStatus?>[null, ...LoanStatus.values])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(status?.label ?? 'All'),
                    selected: _statusFilter == status,
                    onSelected: (_) => setState(() => _statusFilter = status),
                  ),
                ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Expanded(
          child: AsyncContent<List<Loan>>(
            future: _loans,
            onRetry: _reload,
            builder: (context, loans) {
              final visible = _statusFilter == null
                  ? loans
                  : loans
                        .where((loan) => loan.status == _statusFilter)
                        .toList();
              if (visible.isEmpty) {
                return const MessageView(
                  icon: Icons.fact_check_outlined,
                  message: 'No loans with this status',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: visible.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) => LoanTile(
                  loan: visible[index],
                  showRequester: true,
                  actions: _actionsFor(visible[index]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
