
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/match_provider.dart';
import '../../providers/match_history_provider.dart';
import '../matches/matches_screen.dart';
import '../explore/explore_screen.dart';
import '../favourites/favourites_screen.dart';
import '../settings/settings_screen.dart';
import 'dashboard_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _index = 0;
  final _matchesKey = GlobalKey<MatchesScreenState>();

  void _browse(MatchFilter filter) {
    _matchesKey.currentState?.showStatus(filter);
    setState(() => _index = 1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final loading = ref.watch(matchStateProvider.select((s) => s.isLoading));
    final mock = ref.watch(isMockDataProvider);
    // Keep the completed-match archive subscribed even before Explore opens.
    ref.watch(matchHistoryProvider);
    const titles = ['CRICKET LIVE', 'Matches', 'Explore', 'Favourites', 'Settings'];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(children: [
          if (_index == 0) ...[
            Container(width: 36, height: 36,
              decoration: BoxDecoration(color: colors.primary, borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.sports_cricket_rounded, color: colors.onPrimary, size: 23)),
            const SizedBox(width: 10),
          ],
          Flexible(child: Text(titles[_index], style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 21))),
        ]),
        actions: [
          if (_index != 4)
            IconButton(tooltip: 'Search matches', icon: const Icon(Icons.search_rounded),
              onPressed: () {
                _browse(MatchFilter.all);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _matchesKey.currentState?.focusSearch();
                });
              }),
          if (_index == 4)
            IconButton(tooltip: 'Appearance', icon: const Icon(Icons.palette_outlined),
              onPressed: () => showAppearanceSheet(context, ref))
          else
            IconButton(tooltip: 'Refresh scores', icon: const Icon(Icons.refresh_rounded),
              onPressed: loading ? null : ref.read(matchStateProvider.notifier).refresh),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(children: [
        if (mock)
          Container(width: double.infinity, color: colors.surfaceLight,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text('Demo mode · Sample scores', textAlign: TextAlign.center,
              style: TextStyle(color: colors.textSecondary, fontSize: 12))),
        Expanded(child: Center(
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760),
            child: IndexedStack(index: _index, children: [
              DashboardScreen(onBrowse: _browse, onExplore: () => setState(() => _index = 2)),
              MatchesScreen(key: _matchesKey),
              const ExploreScreen(),
              FavouritesScreen(onBrowse: () => _browse(MatchFilter.all)),
              const SettingsScreen(),
            ]),
          ),
        )),
      ]),
      bottomNavigationBar: NavigationBar(
        height: 72,
        backgroundColor: colors.surface,
        indicatorColor: colors.primary.withValues(alpha: .16),
        selectedIndex: _index,
        onDestinationSelected: (index) {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _index = index);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month_rounded), label: 'Matches'),
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore_rounded), label: 'Explore'),
          NavigationDestination(icon: Icon(Icons.bookmark_border_rounded), selectedIcon: Icon(Icons.bookmark_rounded), label: 'Saved'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: 'Settings'),
        ],
      ),
    );
  }
}
