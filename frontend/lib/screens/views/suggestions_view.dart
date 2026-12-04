import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../models/book_suggestion.dart';
import '../../services/library_repository.dart';
import '../../widgets/async_content.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/book_form_dialog.dart';
import '../../widgets/feedback.dart';

/// Administrator view: books students asked the library to add.
class SuggestionsView extends StatefulWidget {
  const SuggestionsView({super.key, required this.repository});

  final LibraryRepository repository;

  @override
  State<SuggestionsView> createState() => _SuggestionsViewState();
}

class _SuggestionsViewState extends State<SuggestionsView> {
  late Future<List<BookSuggestion>> _suggestions = widget.repository
      .fetchSuggestions();
  String? _busyKey;

  void _reload() =>
      setState(() => _suggestions = widget.repository.fetchSuggestions());

  Future<void> _run(
    BookSuggestion suggestion,
    Future<Object?> Function() action,
    String message,
  ) async {
    setState(() => _busyKey = suggestion.key);
    try {
      await action();
      if (mounted) {
        showFeedback(context, message);
        _reload();
      }
    } catch (error) {
      if (mounted) {
        showFeedback(context, error.toString(), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _busyKey = null);
      }
    }
  }

  Future<void> _import(BookSuggestion suggestion) async {
    final copies = await askCopies(context, suggestion.title);
    if (copies == null) {
      return;
    }
    await _run(
      suggestion,
      () => widget.repository.importBook(suggestion.key, copies: copies),
      '"${suggestion.title}" added to the catalog',
    );
  }

  Future<void> _dismiss(BookSuggestion suggestion) => _run(
    suggestion,
    () => widget.repository.dismissSuggestion(suggestion),
    'Suggestion dismissed',
  );

  @override
  Widget build(BuildContext context) {
    return AsyncContent<List<BookSuggestion>>(
      future: _suggestions,
      onRetry: _reload,
      isEmpty: (suggestions) => suggestions.isEmpty,
      emptyIcon: Icons.lightbulb_outline,
      emptyMessage: 'No suggestions from students right now',
      builder: (context, suggestions) => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: suggestions.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final suggestion = suggestions[index];
          return _SuggestionTile(
            suggestion: suggestion,
            isBusy: _busyKey == suggestion.key,
            onImport: () => _import(suggestion),
            onDismiss: () => _dismiss(suggestion),
          );
        },
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.suggestion,
    required this.isBusy,
    required this.onImport,
    required this.onDismiss,
  });

  final BookSuggestion suggestion;
  final bool isBusy;
  final VoidCallback onImport;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final students = suggestion.requests == 1
        ? '1 student asked'
        : '${suggestion.requests} students asked';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCover(url: suggestion.coverUrl, width: 56, borderRadius: 8),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          suggestion.title,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Badge.count(
                        count: suggestion.requests,
                        backgroundColor: theme.colorScheme.primary,
                        textColor: theme.colorScheme.onPrimary,
                      ),
                    ],
                  ),
                  Text(
                    suggestion.author,
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$students · last on ${formatDate(suggestion.lastRequestedAt)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    'Requested by ${suggestion.requestedBy.join(', ')}',
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: isBusy ? null : onImport,
                        icon: const Icon(Icons.download, size: 18),
                        label: const Text('Import to catalog'),
                      ),
                      OutlinedButton.icon(
                        onPressed: isBusy ? null : onDismiss,
                        icon: const Icon(Icons.close, size: 18),
                        label: const Text('Dismiss'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
