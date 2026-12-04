import 'package:material_ui/material_ui.dart';

import '../models/loan.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final LoanStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (status) {
      LoanStatus.pending => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      LoanStatus.approved => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      LoanStatus.returned => (
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
      LoanStatus.rejected => (colors.errorContainer, colors.onErrorContainer),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
      ),
    );
  }
}
