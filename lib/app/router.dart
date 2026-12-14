import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/i18n.dart';
import '../features/account.dart';
import '../features/directory.dart';
import '../features/explore.dart';
import '../features/home.dart';
import '../features/info.dart';
import '../features/local_bus.dart';
import '../features/long_distance.dart';
import '../features/map_page.dart';
import '../features/me.dart';
import '../features/metro.dart';
import '../features/saved_page.dart';
import '../features/search.dart';
import '../features/train.dart';
import '../features/transport.dart';
import '../features/trips.dart';

final rootKey = GlobalKey<NavigatorState>();

final router = GoRouter(
  navigatorKey: rootKey,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_, _) => const HomePage())]),
        StatefulShellBranch(routes: [GoRoute(path: '/transport', builder: (_, _) => const TransportPage())]),
        StatefulShellBranch(routes: [GoRoute(path: '/map', builder: (_, _) => const MapPage())]),
        StatefulShellBranch(routes: [GoRoute(path: '/saved', builder: (_, _) => const SavedPage())]),
        StatefulShellBranch(routes: [GoRoute(path: '/me', builder: (_, _) => const MePage())]),
      ],
    ),
    // Detail pages open above the tab bar.
    GoRoute(parentNavigatorKey: rootKey, path: '/metro', builder: (_, _) => const MetroPage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/metro/:id', builder: (_, s) => StationPage(id: s.pathParameters['id']!)),
    GoRoute(parentNavigatorKey: rootKey, path: '/train', builder: (_, _) => const TrainPage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/train/:id', builder: (_, s) => TrainDetailPage(id: s.pathParameters['id']!)),
    GoRoute(parentNavigatorKey: rootKey, path: '/local-bus', builder: (_, s) => LocalBusPage(from: s.uri.queryParameters['from'], to: s.uri.queryParameters['to'])),
    GoRoute(parentNavigatorKey: rootKey, path: '/local-bus/bus/:id', builder: (_, s) => BusDetailPage(id: s.pathParameters['id']!, from: s.uri.queryParameters['from'], to: s.uri.queryParameters['to'])),
    GoRoute(parentNavigatorKey: rootKey, path: '/local-bus/all', builder: (_, _) => const AllBusesPage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/long-distance', builder: (_, _) => const LongDistancePage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/explore', builder: (_, _) => const ExplorePage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/district/:id', builder: (_, s) => DistrictPage(id: s.pathParameters['id']!)),
    GoRoute(parentNavigatorKey: rootKey, path: '/place/:id', builder: (_, s) => PlacePage(id: s.pathParameters['id']!)),
    GoRoute(parentNavigatorKey: rootKey, path: '/famous', builder: (_, _) => const FamousPage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/restaurants', builder: (_, _) => const DirectoryPage(kind: DirKind.food)),
    GoRoute(parentNavigatorKey: rootKey, path: '/hotels', builder: (_, _) => const DirectoryPage(kind: DirKind.stay)),
    GoRoute(parentNavigatorKey: rootKey, path: '/markets', builder: (_, _) => const DirectoryPage(kind: DirKind.market)),
    GoRoute(parentNavigatorKey: rootKey, path: '/search', builder: (_, s) => SearchPage(q: s.uri.queryParameters['q'] ?? '')),
    GoRoute(parentNavigatorKey: rootKey, path: '/about', builder: (_, _) => const AboutPage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/privacy', builder: (_, _) => const PrivacyPage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/login', builder: (_, _) => const LoginPage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/leaderboard', builder: (_, _) => const LeaderboardPage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/contributions', builder: (_, _) => const MyContributionsPage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/trips', builder: (_, _) => const TripsPage()),
    GoRoute(parentNavigatorKey: rootKey, path: '/trips/:id', builder: (_, s) => TripPage(id: s.pathParameters['id']!)),
    GoRoute(parentNavigatorKey: rootKey, path: '/sources', builder: (_, _) => const SourcesPage()),
  ],
);

class _Shell extends StatelessWidget {
  final StatefulNavigationShell shell;
  const _Shell({required this.shell});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: tx('হোম', 'Home')),
            NavigationDestination(icon: const Icon(Icons.tram_outlined), selectedIcon: const Icon(Icons.tram), label: tx('যাতায়াত', 'Transport')),
            NavigationDestination(icon: const Icon(Icons.map_outlined), selectedIcon: const Icon(Icons.map), label: tx('ম্যাপ', 'Map')),
            NavigationDestination(icon: const Icon(Icons.bookmark_border), selectedIcon: const Icon(Icons.bookmark), label: tx('সেভড', 'Saved')),
            NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: tx('আমি', 'Me')),
          ],
        ),
      );
}
