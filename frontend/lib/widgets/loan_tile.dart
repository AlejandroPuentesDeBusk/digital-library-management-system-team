import 'package:material_ui/material_ui.dart';

import '../core/formatters.dart';
import '../models/loan.dart';
import 'book_cover.dart';
import 'status_chip.dart';

/// One loan with its book, dates and (optionally) who requested it.
class LoanTile extends StatelessWidget {
  const LoanTile({
    super.key,
    required this.loan,
    this.showRequester = false,
    this.actions = const [],
  });

  final Loan loan;
  final bool showRequester;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final dates = [
      'Requested ${formatDate(loan.createdAt)}',
      if (loan.dueAt != null && loan.status == LoanStatus.approved)
        'Due ${formatDate(loan.dueAt)}',
      if (loan.returnedAt != null) 'Returned ${formatDate(loan.returnedAt)}',
    ].join('  ·  ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCover(url: loan.book?.coverUrl, width: 56, borderRadius: 8),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          loan.book?.title ?? 'Book #${loan.bookId}',
                          style: textTheme.titleMedium,
                        ),
                      ),
                      StatusChip(status: loan.status),
                    ],
                  ),
                  if (loan.book != null)
                    Text(
                      loan.book!.author,
                      style: textTheme.bodyMedium?.copyWith(color: muted),
                    ),
                  if (showRequester && loan.user != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${loan.user!.displayName} · ${loan.user!.email}',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    dates,
                    style: textTheme.bodySmall?.copyWith(color: muted),
                  ),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, runSpacing: 8, children: actions),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
