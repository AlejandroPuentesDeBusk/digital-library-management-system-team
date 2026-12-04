import 'package:material_ui/material_ui.dart';

import '../models/book.dart';

/// Values entered in [BookFormDialog].
typedef BookFormData = ({String title, String author, int copies});

/// Dialog to create a book, or edit one when [book] is given.
class BookFormDialog extends StatefulWidget {
  const BookFormDialog({super.key, this.book});

  final Book? book;

  static Future<BookFormData?> show(BuildContext context, {Book? book}) =>
      showDialog<BookFormData>(
        context: context,
        builder: (_) => BookFormDialog(book: book),
      );

  @override
  State<BookFormDialog> createState() => _BookFormDialogState();
}

class _BookFormDialogState extends State<BookFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(text: widget.book?.title);
  late final _authorController = TextEditingController(
    text: widget.book?.author,
  );
  late final _copiesController = TextEditingController(
    text: (widget.book?.copies ?? 1).toString(),
  );

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _copiesController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    Navigator.of(context).pop((
      title: _titleController.text.trim(),
      author: _authorController.text.trim(),
      copies: int.parse(_copiesController.text.trim()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.book != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit book' : 'Add book manually'),
      content: SizedBox(
        width: 360,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _authorController,
                decoration: const InputDecoration(labelText: 'Author'),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _copiesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Copies'),
                validator: _validateCopies,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }

  static String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Required' : null;

  static String? _validateCopies(String? value) {
    final copies = int.tryParse(value?.trim() ?? '');
    if (copies == null || copies < 0 || copies > 1000) {
      return 'Enter a number from 0 to 1000';
    }
    return null;
  }
}

/// Asks how many copies to add when importing from Open Library.
Future<int?> askCopies(BuildContext context, String title) {
  final controller = TextEditingController(text: '1');
  return showDialog<int>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Import book'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(dialogContext).textTheme.titleMedium),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Copies to add'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final copies = int.tryParse(controller.text.trim());
            if (copies != null && copies >= 1 && copies <= 1000) {
              Navigator.of(dialogContext).pop(copies);
            }
          },
          child: const Text('Import'),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}
