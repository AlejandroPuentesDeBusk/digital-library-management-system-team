import 'package:material_ui/material_ui.dart';

import '../../models/app_user.dart';
import '../../models/book.dart';
import '../../services/library_repository.dart';
import '../../widgets/async_content.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/book_form_dialog.dart';
import '../../widgets/feedback.dart';

/// Searches Open Library through our API. Administrators can import results.
class DiscoverView extends StatefulWidget {
  const DiscoverView({super.key, required this.repository, required this.user});

  final LibraryRepository repository;
  final AppUser user;

  @override
  State<DiscoverView> createState() => _DiscoverViewState();
}

class _DiscoverViewState extends State<DiscoverView> {
  final _searchController = TextEditingController();
  Future<List<ExternalBook>>? _results;
  final Set<String> _importedKeys = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search() {
    final query = _searchController.text.trim();
    if (query.length < 2) {
      showFeedback(context, 'Type at least 2 characters', isError: true);
      return;
    }
    setState(() => _results = widget.repository.searchOpenLibrary(query));
  }

  Future<void> _import(ExternalBook book) async {
    final copies = await askCopies(context, book.title);
    if (copies == null) {
      return;
    }
    try {
      await widget.repository.importBook(book.key, copies: copies);
      if (mounted) {
        setState(() => _importedKeys.add(book.key));
        showFeedback(context, '"${book.title}" added to the catalog');
      }
    } catch (error) {
      if (mounted) {
        showFeedback(context, error.toString(), isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: const InputDecoration(
                    hintText: 'Search Open Library by title or author',
                    prefixIcon: Icon(Icons.travel_explore),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(onPressed: _search, child: const Text('Search')),
            ],
          ),
        ),
        Expanded(
          child: _results == null
              ? const MessageView(
                  icon: Icons.public,
                  message:
                      'Find any book in the Open Library catalog.\n'
                      'Results show metadata only; copies live in our catalog.',
                )
              : AsyncContent<List<ExternalBook>>(
                  future: _results!,
                  onRetry: _search,
                  isEmpty: (books) => books.isEmpty,
                  emptyIcon: Icons.search_off,
                  emptyMessage: 'No books found',
                  builder: (context, books) => ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: books.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final book = books[index];
                      return _ResultTile(
                        book: book,
                        canImport: widget.user.isAdmin,
                        isImported: _importedKeys.contains(book.key),
                        onImport: () => _import(book),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    required this.book,
    required this.canImport,
    required this.isImported,
    required this.onImport,
  });

  final ExternalBook book;
  final bool canImport;
  final bool isImported;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            BookCover(url: book.coverUrl, width: 48, borderRadius: 6),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(book.title, style: theme.textTheme.titleMedium),
                  Text(
                    book.author,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(book.key, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            if (canImport)
              isImported
                  ? const Chip(
                      avatar: Icon(Icons.check, size: 18),
                      label: Text('Imported'),
                    )
                  : FilledButton.tonalIcon(
                      onPressed: onImport,
                      icon: const Icon(Icons.download, size: 18),
                      label: const Text('Import'),
                    ),
          ],
        ),
      ),
    );
  }
}
