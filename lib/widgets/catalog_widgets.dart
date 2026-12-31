
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/match_browser.dart';
import '../models/match_model.dart';
import '../models/team_model.dart';
import '../providers/match_provider.dart';
import 'cric_ui.dart';

class TeamAvatar extends StatelessWidget {
  const TeamAvatar({super.key, required this.team, this.size = 44});
  final TeamModel team;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final shortName = team.shortName.trim().isNotEmpty ? team.shortName : '?';
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(size * .25),
        border: Border.all(color: colors.primary.withValues(alpha: .2)),
      ),
      padding: const EdgeInsets.all(6),
      alignment: Alignment.center,
      child: FittedBox(fit: BoxFit.scaleDown,
        child: Text(shortName.toUpperCase(),
          style: TextStyle(color: colors.primary, fontWeight: FontWeight.w900, fontSize: size * .28))),
    );
  }
}

class CatalogCounts extends StatelessWidget {
  const CatalogCounts({super.key, required this.matches});
  final List<MatchModel> matches;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final counts = [
      (label: 'Matches', value: matches.length, color: colors.textPrimary),
      (label: 'Results', value: matches.where((m) => m.isCompleted).length, color: colors.primary),
      (label: 'Upcoming', value: matches.where((m) => m.isUpcoming).length, color: colors.upcomingAmber),
    ];
    return Row(children: [
      for (var index = 0; index < counts.length; index++) ...[
        if (index > 0) const SizedBox(width: 8),
        Expanded(child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(color: colors.surfaceLight, borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${counts[index].value}', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: counts[index].color)),
            Text(counts[index].label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: colors.textMuted)),
          ]),
        )),
      ],
    ]);
  }
}

class CatalogStatusChips extends StatelessWidget {
  const CatalogStatusChips({super.key, required this.selected, required this.onChange});
  final MatchFilter selected;
  final ValueChanged<MatchFilter> onChange;
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final status in MatchFilter.values) Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(status == MatchFilter.completed ? 'Results' : status.label),
            selected: selected == status,
            onSelected: (_) => onChange(status),
          ),
        ),
      ]),
    );
  }
}

List<MatchModel> catalogFilteredMatches(List<MatchModel> matches, MatchFilter filter) =>
    MatchBrowserFilter(status: filter,
      sort: filter == MatchFilter.upcoming ? MatchSort.earliest : MatchSort.newest).apply(matches);

List<Widget> catalogMatchResults(BuildContext context, {
  required List<MatchModel> matches, required bool isLoading,
}) {
  if (matches.isEmpty) {
    if (isLoading) return [];
    return [const EmptyPanel(icon: Icons.event_busy_outlined,
      title: 'No matches for this selection',
      message: 'Try another status or refresh when new matches become available.')];
  }
  return matches.map((match) => linkedMatchCard(context, match)).toList();
}

class CatalogScopeNote extends ConsumerWidget {
  const CatalogScopeNote({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(isMockDataProvider);
    return Text(demo
      ? 'Demo mode · Sample matches and local demo history.'
      : 'Current feed and completed matches saved on this device. Not a complete historical record.',
      style: TextStyle(fontSize: 12, color: AppColors.of(context).textMuted));
  }
}
