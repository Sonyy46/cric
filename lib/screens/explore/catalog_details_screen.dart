
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/match_browser.dart';
import '../../core/utils/match_catalog.dart';
import '../../models/team_model.dart';
import '../../providers/match_history_provider.dart';
import '../../providers/match_provider.dart';
import '../../widgets/catalog_widgets.dart';
import '../../widgets/cric_ui.dart';

void openTeamProfile(BuildContext context, TeamGroup group) {
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => TeamProfileScreen(team: group.team)));
}

void openTournament(BuildContext context, SeriesGroup group) {
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => TournamentScreen(seriesId: group.key, initialTitle: group.title)));
}

class TeamProfileScreen extends ConsumerStatefulWidget {
  const TeamProfileScreen({super.key, required this.team});
  final TeamModel team;
  @override
  ConsumerState<TeamProfileScreen> createState() => _TeamProfileScreenState();
}

class _TeamProfileScreenState extends ConsumerState<TeamProfileScreen> {
  MatchFilter _filter = MatchFilter.all;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(matchStateProvider);
    final matches = ref.watch(matchCatalogProvider)
      .where((match) => involvesTeam(match, teamKey(widget.team.name))).toList();
    final formats = availableFormats(matches);
    final series = groupSeries(matches);
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Team profile')),
      body: MatchPageList(children: [
        ContentPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            TeamAvatar(team: widget.team, size: 66),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.team.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(formats.isEmpty ? 'Cricket team' : formats.join(' · '),
                style: TextStyle(color: colors.textMuted)),
            ])),
          ]),
          const SizedBox(height: 20),
          CatalogCounts(matches: matches),
          const SizedBox(height: 12),
          const CatalogScopeNote(),
        ])),
        if (series.isNotEmpty) ...[
          const SectionTitle('Series & tournaments'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final group in series)
              ActionChip(avatar: Icon(Icons.emoji_events_outlined, size: 17, color: colors.primary),
                label: Text(group.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                onPressed: () => openTournament(context, group)),
          ]),
        ],
        const SectionTitle('Match history'),
        CatalogStatusChips(selected: _filter, onChange: (filter) => setState(() => _filter = filter)),
        const SizedBox(height: 12),
        ...catalogMatchResults(context, matches: catalogFilteredMatches(matches, _filter), isLoading: state.isLoading),
      ]),
    );
  }
}

class TournamentScreen extends ConsumerStatefulWidget {
  const TournamentScreen({super.key, required this.seriesId, required this.initialTitle});
  final String seriesId;
  final String initialTitle;
  @override
  ConsumerState<TournamentScreen> createState() => _TournamentScreenState();
}

class _TournamentScreenState extends ConsumerState<TournamentScreen> {
  MatchFilter _filter = MatchFilter.all;
  String? _team;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(matchStateProvider);
    final matches = ref.watch(matchCatalogProvider)
      .where((m) => seriesKey(m) == widget.seriesId).toList();
    final group = SeriesGroup(widget.seriesId, matches);
    final teams = group.teams;
    final formats = availableFormats(matches);
    final selected = _team == null ? matches : matches.where((m) => involvesTeam(m, _team!)).toList();
    final colors = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(group.isUnclassified ? 'Unclassified matches' : 'Tournament')),
      body: MatchPageList(children: [
        ContentPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)),
              child: Icon(Icons.emoji_events_outlined, color: colors.primary, size: 28)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(matches.isEmpty ? widget.initialTitle : group.title,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text(group.description, style: TextStyle(color: colors.textMuted, fontSize: 12)),
              if (formats.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5),
                child: Text(formats.join(' · '), style: TextStyle(color: colors.primary, fontWeight: FontWeight.w600))),
            ])),
          ]),
          const SizedBox(height: 18),
          CatalogCounts(matches: matches),
          const SizedBox(height: 12),
          const CatalogScopeNote(),
        ])),
        if (teams.isNotEmpty) ...[
          SectionTitle('Teams (${teams.length})', action: 'View teams', onAction: () {
            showModalBottomSheet<void>(
              context: context, showDragHandle: true, isScrollControlled: true,
              builder: (sheetContext) => SafeArea(child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheetContext).height * .7),
                child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
                  const SectionTitle('Participating teams'),
                  for (final team in teams) ListTile(
                    leading: TeamAvatar(team: team.team),
                    title: Text(team.team.name),
                    subtitle: Text('${team.matches.length} matches in this group'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      openTeamProfile(context, team);
                    },
                  ),
                ]),
              )),
            );
          }),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            Padding(padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: const Text('All teams'), selected: _team == null,
                onSelected: (_) => setState(() => _team = null))),
            for (final team in teams)
              Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(
                label: Text(team.team.name), selected: _team == team.key,
                onSelected: (_) => setState(() => _team = team.key))),
          ])),
        ],
        const SectionTitle('Tournament matches'),
        CatalogStatusChips(selected: _filter, onChange: (filter) => setState(() => _filter = filter)),
        const SizedBox(height: 12),
        ...catalogMatchResults(context, matches: catalogFilteredMatches(selected, _filter), isLoading: state.isLoading),
      ]),
    );
  }
}

class FormatMatchesScreen extends ConsumerStatefulWidget {
  const FormatMatchesScreen({super.key, required this.format});
  final String format;
  @override
  ConsumerState<FormatMatchesScreen> createState() => _FormatMatchesScreenState();
}

class _FormatMatchesScreenState extends ConsumerState<FormatMatchesScreen> {
  MatchFilter _filter = MatchFilter.all;
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(matchStateProvider);
    final matches = ref.watch(matchCatalogProvider)
      .where((m) => m.matchType?.trim().toUpperCase() == widget.format).toList();
    return Scaffold(
      appBar: AppBar(title: Text('${widget.format} matches')),
      body: MatchPageList(children: [
        ContentPanel(child: Column(children: [
          CatalogCounts(matches: matches),
          const SizedBox(height: 12),
          const CatalogScopeNote(),
        ])),
        const SectionTitle('Fixtures & results'),
        CatalogStatusChips(selected: _filter, onChange: (filter) => setState(() => _filter = filter)),
        const SizedBox(height: 12),
        ...catalogMatchResults(context, matches: catalogFilteredMatches(matches, _filter), isLoading: state.isLoading),
      ]),
    );
  }
}
