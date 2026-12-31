
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/match_browser.dart';
import '../../models/match_model.dart';
import '../../providers/match_provider.dart';
import '../../widgets/cric_ui.dart';

enum ExploreCategory { teams, series, formats }

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});
  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  ExploreCategory _category = ExploreCategory.teams;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(matchStateProvider);
    final entries = <String, int>{};
    for (final match in state.matches) {
      for (final label in _labels(match, _category).toSet()) {
        if (label.trim().isNotEmpty) entries.update(label, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final labels = entries.keys.where((e) => e.toLowerCase().contains(_query.trim().toLowerCase())).toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final colors = AppColors.of(context);
    return MatchPageList(children: [
      Text('Discover cricket', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: colors.textPrimary)),
      const SizedBox(height: 5),
      Text('Browse teams, competitions and formats in the current match feed.',
        style: TextStyle(color: colors.textMuted)),
      const SizedBox(height: 18),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final category in ExploreCategory.values)
          ChoiceChip(label: Text(switch (category) {
            ExploreCategory.teams => 'Teams', ExploreCategory.series => 'Series',
            ExploreCategory.formats => 'Formats',
          }), selected: category == _category,
            onSelected: (_) => setState(() => _category = category)),
      ]),
      const SizedBox(height: 12),
      TextField(onChanged: (value) => setState(() => _query = value),
        decoration: InputDecoration(hintText: 'Search ${_category.name}',
          prefixIcon: const Icon(Icons.search), filled: true, fillColor: colors.cardBg,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
      SectionTitle('${labels.length} ${_category.name}'),
      if (labels.isEmpty && !state.isLoading && state.error == null)
        const EmptyPanel(icon: Icons.explore_off_outlined, title: 'Nothing to show yet',
          message: 'Try another search or check for new matches.'),
      ...labels.map((label) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: ContentPanel(padding: EdgeInsets.zero, child: ListTile(
          leading: CircleAvatar(backgroundColor: colors.surfaceLight,
            child: Icon(switch (_category) {
              ExploreCategory.teams => Icons.groups_outlined,
              ExploreCategory.series => Icons.emoji_events_outlined,
              ExploreCategory.formats => Icons.sports_cricket_outlined,
            }, color: colors.primary)),
          title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${entries[label]} available ${entries[label] == 1 ? 'match' : 'matches'}'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.push(context, MaterialPageRoute<void>(
            builder: (_) => ExploreMatchesScreen(label: label, category: _category))),
        )),
      )),
    ]);
  }
}

List<String> _labels(MatchModel match, ExploreCategory category) =>
  switch (category) {
    ExploreCategory.teams => [match.team1.name, match.team2.name],
    ExploreCategory.series => [match.seriesName],
    ExploreCategory.formats => availableFormats([match]),
  };

class ExploreMatchesScreen extends ConsumerWidget {
  const ExploreMatchesScreen({super.key, required this.label, required this.category});
  final String label;
  final ExploreCategory category;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(matchStateProvider);
    final matches = state.matches.where((m) => _labels(m, category).contains(label)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(label)),
      body: MatchPageList(children: [
        SectionTitle('${matches.length} available matches'),
        if (matches.isEmpty && !state.isLoading)
          const EmptyPanel(icon: Icons.event_busy_outlined, title: 'No matches in the current feed',
            message: 'This selection may appear again in a future update.'),
        ...matches.map((m) => linkedMatchCard(context, m)),
      ]),
    );
  }
}
