import 'package:material_ui/material_ui.dart';

import '../../models/dashboard_stats.dart';
import '../../models/loan.dart';
import '../../services/library_repository.dart';
import '../../widgets/async_content.dart';

/// Administrator view: general indicators of the library.
class DashboardView extends StatefulWidget {
  const DashboardView({super.key, required this.repository});

  final LibraryRepository repository;

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  late Future<DashboardStats> _stats = widget.repository.fetchDashboard();

  void _reload() => setState(() => _stats = widget.repository.fetchDashboard());

  @override
  Widget build(BuildContext context) {
    return AsyncContent<DashboardStats>(
      future: _stats,
      onRetry: _reload,
      builder: (context, stats) {
        final cards = [
          (Icons.menu_book_outlined, 'Titles', stats.books),
          (Icons.library_books_outlined, 'Copies owned', stats.totalCopies),
          (
            Icons.check_circle_outline,
            'Copies available',
            stats.availableCopies,
          ),
          (Icons.school_outlined, 'Students', stats.students),
          (
            Icons.hourglass_top,
            'Pending requests',
            stats.loans[LoanStatus.pending]!,
          ),
          (
            Icons.bookmark_added_outlined,
            'On loan',
            stats.loans[LoanStatus.approved]!,
          ),
          (
            Icons.assignment_return_outlined,
            'Returned',
            stats.loans[LoanStatus.returned]!,
          ),
          (Icons.block, 'Rejected', stats.loans[LoanStatus.rejected]!),
          (
            Icons.lightbulb_outline,
            'Book suggestions',
            stats.pendingSuggestions,
          ),
        ];

        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.6,
            ),
            itemCount: cards.length,
            itemBuilder: (context, index) {
              final (icon, label, value) = cards[index];
              return _StatCard(icon: icon, label: label, value: value);
            },
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            Text('$value', style: theme.textTheme.headlineMedium),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
