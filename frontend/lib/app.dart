import 'package:material_ui/material_ui.dart';

import 'core/api_client.dart';
import 'core/app_theme.dart';
import 'models/app_user.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/library_repository.dart';

class DigitalLibraryApp extends StatefulWidget {
  const DigitalLibraryApp({super.key, this.repository});

  /// Injected in tests; the real app builds its own.
  final LibraryRepository? repository;

  @override
  State<DigitalLibraryApp> createState() => _DigitalLibraryAppState();
}

class _DigitalLibraryAppState extends State<DigitalLibraryApp> {
  late final LibraryRepository _repository =
      widget.repository ?? LibraryRepository(ApiClient());
  AppUser? _user;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Digital Library',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: _user == null
          ? LoginScreen(
              repository: _repository,
              onSignedIn: (user) => setState(() => _user = user),
            )
          : HomeScreen(
              repository: _repository,
              user: _user!,
              onSignedOut: () => setState(() => _user = null),
            ),
    );
  }
}
