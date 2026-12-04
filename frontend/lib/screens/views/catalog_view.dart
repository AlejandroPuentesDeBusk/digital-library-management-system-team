import 'package:material_ui/material_ui.dart';

import '../../models/app_user.dart';
import '../../models/book.dart';
import '../../services/library_repository.dart';
import '../../widgets/async_content.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/book_form_dialog.dart';
import '../../widgets/feedback.dart';

/// Local catalog. Students request loans; administrators add, edit,
/// import and delete books.
class CatalogView extends StatefulWidget {
  const CatalogView({
    super.key,
    required this.repository,
    required this.user,
    required this.onOpenLibrary,
  });

  final LibraryRepository repository;
  final AppUser user;

  /// Opens the Open Library search page, where books are imported.
  final VoidCallback onOpenLibrary;

  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  late Future<List<Book>> _books = widget.repository.fetchBooks();
  String _filter = '';
  int? _busyBookId;

  void _reload() => setState(() => _books = widget.repository.fetchBooks());

  Future<void> _requestLoan(Book book) async {
    setState(() => _busyBookId = book.id);
    try {
      await widget.repository.requestLoan(book.id);
      if (mounted) {
        showFeedback(
          context,
          'Loan requested for "${book.title}". An administrator will review it.',
        );
      }
    } catch (error) {
      if (mounted) {
        showFeedback(context, error.toString(), isError: true);
      }
    } finally {
      if (mounted) {
        setState(() => _busyBookId = null);
      }
    }
  }

  Future<void> _addBook() async {
    final data = await BookFormDialog.show(context);
    if (data == null) {
      return;
    }
    await _save(
      () => widget.repository.createBook(
        title: data.title,
        author: data.author,
        copies: data.copies,
      ),
      'Book added',
    );
  }

  Future<void> _editBook(Book book) async {
    final data = await BookFormDialog.show(context, book: book);
    if (data == null) {
      return;
    }
    await _save(
      () => widget.repository.updateBook(
        book.id,
        title: data.title,
        author: data.author,
        copies: data.copies,
      ),
      'Book updated',
    );
  }

  Future<void> _deleteBook(Book book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('Delete book?'),
        content: SizedBox(
          width: 380,
          child: Text(
            '"${book.title}" will be removed from the catalog, together with '
            'its returned and rejected loan history. This cannot be undone.\n\n'
            'Books with pending or active loans cannot be deleted.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await _save(
      () => widget.repository.deleteBook(book.id),
      '"${book.title}" deleted',
    );
  }

  Future<void> _save(Future<Object?> Function() action, String success) async {
    try {
      await action();
      if (mounted) {
        showFeedback(context, success);
        _reload();
      }
    } catch (error) {
      if (mounted) {
        showFeedback(context, error.toString(), isError: true);
      }
    }
  }

  List<Book> _visible(List<Book> books) {
    final query = _filter.trim().toLowerCase();
    if (query.isEmpty) {
      return books;
    }
    return books
        .where(
          (book) =>
              book.title.toLowerCase().contains(query) ||
              book.author.toLowerCase().contains(query),
        )
        .toList();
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
                  decoration: const InputDecoration(
                    hintText: 'Filter by title or author',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (value) => setState(() => _filter = value),
                ),
              ),
              const SizedBox(width: 12),
              if (widget.user.isAdmin) ...[
                FilledButton.icon(
                  onPressed: widget.onOpenLibrary,
                  icon: const Icon(Icons.travel_explore),
                  label: const Text('Import from Open Library'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _addBook,
                  icon: const Icon(Icons.edit_note),
                  label: const Text('Add manually'),
                ),
              ],
              IconButton(
                tooltip: 'Refresh',
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Expanded(
          child: AsyncContent<List<Book>>(
            future: _books,
            onRetry: _reload,
            isEmpty: (books) => books.isEmpty,
            emptyIcon: Icons.menu_book_outlined,
            emptyMessage: 'The catalog is empty',
            builder: (context, books) {
              final visible = _visible(books);
              if (visible.isEmpty) {
                return const MessageView(
                  icon: Icons.search_off,
                  message: 'No books match your filter',
                );
              }
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.48,
                ),
                itemCount: visible.length,
                itemBuilder: (context, index) => _BookCard(
                  book: visible[index],
                  isAdmin: widget.user.isAdmin,
                  isBusy: _busyBookId == visible[index].id,
                  onRequest: () => _requestLoan(visible[index]),
                  onEdit: () => _editBook(visible[index]),
                  onDelete: () => _deleteBook(visible[index]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.book,
    required this.isAdmin,
    required this.isBusy,
    required this.onRequest,
    required this.onEdit,
    required this.onDelete,
  });

  final Book book;
  final bool isAdmin;
  final bool isBusy;
  final VoidCallback onRequest;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final availabilityColor = book.isAvailable
        ? theme.colorScheme.primary
        : theme.colorScheme.error;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCover(url: book.coverUrl),
            const SizedBox(height: 10),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
            Text(
              book.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            Text(
              '${book.availableCopies} of ${book.copies} available',
              style: theme.textTheme.labelMedium?.copyWith(
                color: availabilityColor,
              ),
            ),
            const SizedBox(height: 6),
            if (isAdmin)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Delete',
                    onPressed: onDelete,
                    color: theme.colorScheme.error,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              )
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  onPressed: isBusy ? null : onRequest,
                  child: Text(isBusy ? 'Requesting…' : 'Request loan'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
