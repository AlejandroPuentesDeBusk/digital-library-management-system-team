import 'package:material_ui/material_ui.dart';

/// Cover image from Open Library, with a placeholder when it is missing.
class BookCover extends StatelessWidget {
  const BookCover({super.key, this.url, this.width, this.borderRadius = 12});

  final String? url;
  final double? width;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Center(
        child: Icon(
          Icons.menu_book_rounded,
          color: Theme.of(context).colorScheme.onSecondaryContainer,
        ),
      ),
    );

    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: url == null
              ? placeholder
              : Image.network(
                  url!,
                  fit: BoxFit.cover,
                  webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                  errorBuilder: (_, _, _) => placeholder,
                ),
        ),
      ),
    );
  }
}
