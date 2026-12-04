import 'package:material_ui/material_ui.dart';

import '../../models/app_user.dart';
import '../../models/book.dart';
import '../../services/library_repository.dart';
import '../../widgets/async_content.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/book_form_dialog.dart';
import '../../widgets/feedback.dart';

/// Searches Open Library through our API.
///
/// Students can request a loan when the library owns the book, or ask the
/// library to add it. Administrators import results into the catalog.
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

  /// Changes made in this session, shown without searching again.
  final Set<String> _importedKeys = {};
  final Set<String> _suggestedKeys = {};
  final Set<int> _requestedBookIds = {};
  String? _busyKey;

  bool get _isAdmin => widget.user.isAdmin;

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

  Future<void> _run(
    ExternalBook book,
    Future<void> Function() action,
    void Function() onSuccess,
    String message,
  ) async {
    setState(() => _busyKey = book.key);
    try {
      await action();
      if (mounted) {
        setState(onSuccess);
        showFeedback(context, message);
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

  Future<void> _import(ExternalBook book) async {
    final copies = await askCopies(context, book.title);
    if (copies == null) {
      return;
    }
    await _run(
      book,
      () => widget.repository.importBook(book.key, copies: copies),
      () => _importedKeys.add(book.key),
      '"${book.title}" added to the catalog',
    );
  }

  Future<void> _suggest(ExternalBook book) => _run(
    book,
    () => widget.repository.suggestBook(book.key),
    () => _suggestedKeys.add(book.key),
    'Thanks! The librarian will review your suggestion for "${book.title}".',
  );

  Future<void> _requestLoan(ExternalBook book) => _run(
    book,
    () => widget.repository.requestLoan(book.bookId!),
    () => _requestedBookIds.add(book.bookId!),
    'Loan requested for "${book.title}". An administrator will review it.',
  );

  Widget _actionFor(ExternalBook book) {
    final isBusy = _busyKey == book.key;

    if (_isAdmin) {
      if (book.isInLibrary || _importedKeys.contains(book.key)) {
        return const _StatusLabel(icon: Icons.check, text: 'In catalog');
      }
      return FilledButton.tonalIcon(
        onPressed: isBusy ? null : () => _import(book),
        icon: const Icon(Icons.download, size: 18),
        label: const Text('Import'),
      );
    }

    if (book.isInLibrary) {
      final requested = _requestedBookIds.contains(book.bookId);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'In our library · ${book.availableCopies} available',
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: Theme.of(context).colorScheme.primary),
          ),
          const SizedBox(height: 6),
          requested
              ? const _StatusLabel(icon: Icons.check, text: 'Requested')
              : FilledButton.tonal(
                  onPressed: isBusy ? null : () => _requestLoan(book),
                  child: const Text('Request loan'),
                ),
        ],
      );
    }

    if (book.suggestedByMe || _suggestedKeys.contains(book.key)) {
      return const _StatusLabel(
        icon: Icons.mark_email_read_outlined,
        text: 'Suggested',
      );
    }
    return OutlinedButton.icon(
      onPressed: isBusy ? null : () => _suggest(book),
      icon: const Icon(Icons.lightbulb_outline, size: 18),
      label: const Text('Ask the library to add it'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final introduction = _isAdmin
        ? 'Find any book in Open Library and import it into the catalog.\n'
              'Books requested by students are on the Suggestions page.'
        : 'Search any book in Open Library.\n'
              'If the library has it, request a loan; if not, ask the library '
              'to add it.';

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
              ? MessageView(icon: Icons.public, message: introduction)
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
                    itemBuilder: (context, index) => _ResultTile(
                      book: books[index],
                      action: _actionFor(books[index]),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.book, required this.action});

  final ExternalBook book;
  final Widget action;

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
            const SizedBox(width: 12),
            action,
          ],
        ),
      ),
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Chip(avatar: Icon(icon, size: 18), label: Text(text));
  }
}
