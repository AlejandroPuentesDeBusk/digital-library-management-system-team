import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../services/library_repository.dart';
import 'views/catalog_view.dart';
import 'views/dashboard_view.dart';
import 'views/discover_view.dart';
import 'views/loan_requests_view.dart';
import 'views/my_loans_view.dart';
import 'views/suggestions_view.dart';
import 'views/users_view.dart';

typedef _Section = ({String label, IconData icon, Widget view});

/// Main shell after sign-in. Students and administrators see different sections.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repository,
    required this.user,
    required this.onSignedOut,
  });

  final LibraryRepository repository;
  final AppUser user;
  final VoidCallback onSignedOut;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const double _wideLayoutBreakpoint = 840;

  /// Position of the "Open Library" section for both roles.
  static const int _openLibraryIndex = 1;

  int _selectedIndex = 0;

  List<_Section> get _sections {
    final repository = widget.repository;
    final user = widget.user;
    return [
      (
        label: 'Catalog',
        icon: Icons.menu_book_outlined,
        view: CatalogView(
          repository: repository,
          user: user,
          onOpenLibrary: () =>
              setState(() => _selectedIndex = _openLibraryIndex),
        ),
      ),
      (
        label: 'Open Library',
        icon: Icons.travel_explore,
        view: DiscoverView(repository: repository, user: user),
      ),
      if (!user.isAdmin)
        (
          label: 'My loans',
          icon: Icons.bookmark_outline,
          view: MyLoansView(repository: repository),
        ),
      if (user.isAdmin) ...[
        (
          label: 'Requests',
          icon: Icons.fact_check_outlined,
          view: LoanRequestsView(repository: repository),
        ),
        (
          label: 'Suggestions',
          icon: Icons.lightbulb_outline,
          view: SuggestionsView(repository: repository),
        ),
        (
          label: 'Users',
          icon: Icons.people_outline,
          view: UsersView(repository: repository),
        ),
        (
          label: 'Dashboard',
          icon: Icons.insights_outlined,
          view: DashboardView(repository: repository),
        ),
      ],
    ];
  }

  Future<void> _signOut() async {
    try {
      await widget.repository.signOut();
    } finally {
      widget.onSignedOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = _sections;
    final current = sections[_selectedIndex];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _wideLayoutBreakpoint;

        return Scaffold(
          appBar: AppBar(
            title: Text(current.label),
            actions: [
              _UserBadge(user: widget.user),
              IconButton(
                tooltip: 'Sign out',
                icon: const Icon(Icons.logout),
                onPressed: _signOut,
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Row(
            children: [
              if (isWide)
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  labelType: NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Icon(
                      Icons.auto_stories_rounded,
                      size: 32,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  onDestinationSelected: (index) =>
                      setState(() => _selectedIndex = index),
                  destinations: [
                    for (final section in sections)
                      NavigationRailDestination(
                        icon: Icon(section.icon),
                        label: Text(section.label),
                      ),
                  ],
                ),
              Expanded(
                child: KeyedSubtree(
                  key: ValueKey(current.label),
                  child: current.view,
                ),
              ),
            ],
          ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) =>
                      setState(() => _selectedIndex = index),
                  destinations: [
                    for (final section in sections)
                      NavigationDestination(
                        icon: Icon(section.icon),
                        label: section.label,
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _UserBadge extends StatelessWidget {
  const _UserBadge({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Text(user.initials, style: theme.textTheme.labelMedium),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.displayName, style: theme.textTheme.labelLarge),
              Text(
                user.isAdmin ? 'Administrator' : 'Student',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
