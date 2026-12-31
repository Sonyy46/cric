
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/match_browser.dart';
import '../../core/utils/match_catalog.dart';
import '../../providers/match_history_provider.dart';
import '../../providers/match_provider.dart';
import '../../widgets/catalog_widgets.dart';
import '../../widgets/cric_ui.dart';
import 'catalog_details_screen.dart';

enum ExploreCategory { teams, series, formats }

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});
  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  ExploreCategory _category = ExploreCategory.teams;
  final _search = TextEditingController();
  final _scroll = ScrollController();

  void _selectCategory(ExploreCategory category) {
    if (category == _category) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _category = category;
      _search.clear();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }
  String get _query => _search.text.trim().toLowerCase();

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _matches(String text) => text.toLowerCase().contains(_query);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(matchStateProvider);
    final catalog = ref.watch(matchCatalogProvider);
    final teams = groupTeams(catalog).where((group) =>
      _matches(group.team.name) || _matches(group.team.shortName)).toList();
    final series = groupSeries(catalog).where((group) => _matches(group.title) ||
      _matches(group.providerId ?? '') || group.teams.any((team) => _matches(team.team.name))).toList();
    final formats = availableFormats(catalog).where(_matches).toList();
    final colors = AppColors.of(context);
    final count = switch (_category) {
      ExploreCategory.teams => teams.length,
      ExploreCategory.series => series.length,
      ExploreCategory.formats => formats.length,
    };
    final label = switch (_category) {
      ExploreCategory.teams => 'teams',
      ExploreCategory.series => 'tournaments',
      ExploreCategory.formats => 'formats',
    };

    Widget tile({required Widget icon, required String title, required String subtitle,
        required VoidCallback onTap}) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ContentPanel(padding: EdgeInsets.zero, child: ListTile(
        leading: icon, title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right_rounded), onTap: onTap,
      )),
    );

    return MatchPageList(controller: _scroll, children: [
      Text('Discover cricket', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: colors.textPrimary)),
      const SizedBox(height: 6),
      const CatalogScopeNote(),
      const SizedBox(height: 16),
      _ExploreCategoryBar(selected: _category, onSelect: _selectCategory),
      const SizedBox(height: 12),
      TextField(key: const ValueKey('explore-search'), controller: _search, onChanged: (_) => setState(() {}),
        decoration: InputDecoration(hintText: 'Search $label', prefixIcon: const Icon(Icons.search),
          suffixIcon: _query.isEmpty ? null : IconButton(icon: const Icon(Icons.close),
            tooltip: 'Clear explore search', onPressed: () => setState(_search.clear)),
          filled: true, fillColor: colors.cardBg,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
      SectionTitle('$count $label', key: ValueKey('explore-count-${_category.name}')),
      if (count == 0 && !state.isLoading)
        const EmptyPanel(icon: Icons.explore_off_outlined, title: 'Nothing to show yet',
          message: 'Try another search or check for new matches.'),
      if (_category == ExploreCategory.teams)
        ...teams.map((group) => tile(
          icon: TeamAvatar(team: group.team),
          title: group.team.name,
          subtitle: '${group.matches.length} matches · ${group.matches.where((m) => m.isCompleted).length} results',
          onTap: () => openTeamProfile(context, group),
        )),
      if (_category == ExploreCategory.series)
        ...series.map((group) => tile(
          icon: CircleAvatar(backgroundColor: colors.surfaceLight,
            child: Icon(Icons.emoji_events_outlined, color: colors.primary)),
          title: group.title,
          subtitle: '${group.matches.length} matches · ${group.description}',
          onTap: () => openTournament(context, group),
        )),
      if (_category == ExploreCategory.formats)
        ...formats.map((format) => tile(
          icon: CircleAvatar(backgroundColor: colors.surfaceLight,
            child: Icon(Icons.sports_cricket_outlined, color: colors.primary)),
          title: format,
          subtitle: '${catalog.where((m) => m.matchType?.trim().toUpperCase() == format).length} matches',
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(
            builder: (_) => FormatMatchesScreen(format: format))),
        )),
    ]);
  }
}

/// Explicit full-width category tap targets with a visible selected state.
class _ExploreCategoryBar extends StatelessWidget {
  const _ExploreCategoryBar({required this.selected, required this.onSelect});
  final ExploreCategory selected;
  final ValueChanged<ExploreCategory> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(children: [
      for (final category in ExploreCategory.values) ...[
        if (category != ExploreCategory.teams) const SizedBox(width: 6),
        Expanded(child: Semantics(
          selected: category == selected,
          child: TextButton(
            key: ValueKey('explore-category-${category.name}'),
            onPressed: () => onSelect(category),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 10),
              backgroundColor: category == selected ? colors.primary : colors.cardBg,
              foregroundColor: category == selected ? colors.onPrimary : colors.textPrimary,
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              side: BorderSide(color: category == selected ? colors.primary : colors.border),
            ),
            child: FittedBox(fit: BoxFit.scaleDown, child: Text(switch (category) {
              ExploreCategory.teams => 'Teams',
              ExploreCategory.series => 'Tournaments',
              ExploreCategory.formats => 'Formats',
            }, maxLines: 1)),
          ),
        )),
      ],
    ]);
  }
}
