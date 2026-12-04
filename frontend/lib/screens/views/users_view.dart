import 'package:material_ui/material_ui.dart';

import '../../models/app_user.dart';
import '../../services/library_repository.dart';
import '../../widgets/async_content.dart';

/// Administrator view: registered accounts and their roles.
class UsersView extends StatefulWidget {
  const UsersView({super.key, required this.repository});

  final LibraryRepository repository;

  @override
  State<UsersView> createState() => _UsersViewState();
}

class _UsersViewState extends State<UsersView> {
  late Future<List<AppUser>> _users = widget.repository.fetchUsers();

  void _reload() => setState(() => _users = widget.repository.fetchUsers());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AsyncContent<List<AppUser>>(
      future: _users,
      onRetry: _reload,
      isEmpty: (users) => users.isEmpty,
      emptyMessage: 'No users yet',
      builder: (context, users) => ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: users.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final user = users[index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(user.initials),
              ),
              title: Text(user.displayName),
              subtitle: Text(user.email),
              trailing: Chip(
                label: Text(user.isAdmin ? 'Administrator' : 'Student'),
                avatar: Icon(
                  user.isAdmin ? Icons.shield_outlined : Icons.school_outlined,
                  size: 18,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
