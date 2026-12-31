
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/match_catalog.dart';
import '../../models/match_model.dart';
import '../../providers/favourites_provider.dart';
import '../../providers/match_provider.dart';
import '../../providers/match_history_provider.dart';
import '../explore/catalog_details_screen.dart';
import '../../widgets/catalog_widgets.dart';
import '../../widgets/cric_ui.dart';
import '../../widgets/match_card.dart';

class MatchDetailsScreen extends ConsumerStatefulWidget {
  const MatchDetailsScreen({super.key, required this.matchId, this.initialMatch});
  final String matchId;
  final MatchModel? initialMatch;
  @override
  ConsumerState<MatchDetailsScreen> createState() => _MatchDetailsScreenState();
}

class _MatchDetailsScreenState extends ConsumerState<MatchDetailsScreen> {
  int _tab = 0;
  MatchModel? _lastSeen;

  Future<void> _copy(MatchModel match) async {
    String score(String name, String? score, String? overs) =>
      '$name: ${score ?? 'No score'}${overs == null ? '' : ' ($overs ov)'}';
    final value = [
      if (ref.read(isMockDataProvider)) 'Demo match — sample scores',
      match.seriesName,
      score(match.team1.name, match.team1Score, match.team1Overs),
      score(match.team2.name, match.team2Score, match.team2Overs),
      match.displayStatusNote,
      if (match.isStale && match.freshnessExplanation != null) match.freshnessExplanation!,
      if (match.matchDate != null) DateFormatter.formatMatchTime(match.matchDate),
      if (match.updatedAt != null) DateFormatter.formatUpdatedAt(match.updatedAt),
      if (!ref.read(isMockDataProvider)) 'Scores may be delayed.',
    ].join('\n');
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Match summary copied')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not copy match summary')));
    }
  }

  Future<void> _actions(MatchModel match) async {
    final saved = ref.read(favouritesProvider).contains(match.matchId);
    final action = await showModalBottomSheet<String>(
      context: context, showDragHandle: true,
      builder: (context) => SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.all(12), child: Text('Match actions',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
          ListTile(leading: Icon(saved ? Icons.bookmark_remove_outlined : Icons.bookmark_add_outlined),
            title: Text(saved ? 'Remove from favourites' : 'Save to favourites'),
            onTap: () => Navigator.pop(context, 'save')),
          ListTile(leading: const Icon(Icons.copy_rounded), title: const Text('Copy match summary'),
            onTap: () => Navigator.pop(context, 'copy')),
          ListTile(leading: const Icon(Icons.info_outline), title: const Text('Match information'),
            onTap: () => Navigator.pop(context, 'info')),
        ]),
      )),
    );
    if (!mounted) return;
    if (action == 'save') {
      try {
        await ref.read(favouritesProvider.notifier).toggle(match.matchId);
      } catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Changed for this session; device storage was unavailable.')));
      }
    } else if (action == 'copy') {
      await _copy(match);
    } else if (action == 'info') {
      setState(() => _tab = 2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(matchStateProvider);
    final colors = AppColors.of(context);
    final current = state.matches.where((m) => m.matchId == widget.matchId).firstOrNull;
    if (current != null) _lastSeen = current;
    final catalog = ref.watch(matchCatalogProvider);
    final archived = catalog.where((m) => m.matchId == widget.matchId).firstOrNull;
    final found = current?.isStale == true && archived?.isCompleted == true
      ? archived : current ?? archived ?? _lastSeen ?? widget.initialMatch;
    if (found == null) return Scaffold(appBar: AppBar(title: const Text('Match details')),
      body: Center(child: Padding(padding: const EdgeInsets.all(16), child:
        EmptyPanel(icon: Icons.sports_cricket, title: 'Match unavailable',
          message: 'It is not part of the current match feed.', action: 'Go back',
          onAction: () => Navigator.pop(context)))));
    final mock = ref.watch(isMockDataProvider);
    final match = current == null && !mock
      ? found.withFreshness(DateTime.now(), refreshFailed: true) : found;
    return Scaffold(
      appBar: AppBar(title: const Text('Match centre'), actions: [
        FavouriteButton(matchId: match.matchId),
        IconButton(tooltip: 'Match actions', icon: const Icon(Icons.more_vert),
          onPressed: () => _actions(match)),
      ]),
      body: MatchPageList(children: [
        if (mock) Padding(padding: const EdgeInsets.only(bottom: 12),
          child: Text('Demo match · Sample scores', style: TextStyle(color: colors.textMuted))),
        if (current == null)
          const Padding(padding: EdgeInsets.only(bottom: 12),
            child: Text('This match is outside the current feed. Showing the last available details.')),
        MatchCard(match: match, featured: true, showBookmark: false),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (final entry in ['Overview', 'Scores', 'Match info'].asMap().entries)
            Padding(padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: Text(entry.value), selected: _tab == entry.key,
                onSelected: (_) => setState(() => _tab = entry.key))),
        ])),
        const SizedBox(height: 8),
        if (_tab == 0) ...[
          const SectionTitle('Match summary'),
          ContentPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(match.displayStatusNote,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            if (match.isStale && match.freshnessExplanation != null) ...[
              const SizedBox(height: 8),
              Text(match.freshnessExplanation!, style: TextStyle(color: colors.upcomingAmber)),
            ],
            const SizedBox(height: 12),
            _InfoRow(icon: Icons.location_on_outlined, title: 'Venue', value: match.venue ?? 'Not available'),
            _InfoRow(icon: Icons.calendar_today_outlined, title: 'Date & time', value: DateFormatter.formatMatchTime(match.matchDate)),
            if (!match.isStale && match.target?.isNotEmpty == true)
              _InfoRow(icon: Icons.flag_outlined, title: 'Target', value: match.target!),
          ])),
          if (match.recentBalls?.isNotEmpty == true) ...[
            SectionTitle(match.isStale ? 'Last reported balls' : 'Recent balls'),
            ContentPanel(child: Wrap(spacing: 8, runSpacing: 8, children: match.recentBalls!.map((ball) {
              final special = ball == 'W' ? colors.liveRed : ball == '4' || ball == '6' ? colors.primary : colors.textSecondary;
              return CircleAvatar(backgroundColor: special.withValues(alpha: .15), foregroundColor: special,
                child: Text(ball, style: const TextStyle(fontWeight: FontWeight.w800)));
            }).toList())),
          ],
          const SectionTitle('Explore teams'),
          ContentPanel(padding: EdgeInsets.zero, child: Column(children: [
            for (final team in [match.team1, match.team2]) ListTile(
              leading: TeamAvatar(team: team),
              title: Text(team.name),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => TeamProfileScreen(team: team))),
            ),
          ])),
          const SizedBox(height: 16),
          OutlinedButton.icon(onPressed: () => _copy(match), icon: const Icon(Icons.copy_rounded),
            label: const Text('Copy match summary')),
        ] else if (_tab == 1) ...[
          SectionTitle(match.isStale ? 'Last reported scores' : 'Team scores'),
          ContentPanel(child: Column(children: [
            _ScoreRow(name: match.team1.name, score: match.team1Score, overs: match.team1Overs),
            Divider(color: colors.border),
            _ScoreRow(name: match.team2.name, score: match.team2Score, overs: match.team2Overs),
          ])),
          const SizedBox(height: 12),
          Text('Individual batting and bowling figures are not available in the current feed.',
            style: TextStyle(color: colors.textMuted)),
        ] else ...[
          const SectionTitle('Match information'),
          ContentPanel(child: Column(children: [
            _InfoRow(icon: Icons.emoji_events_outlined, title: 'Series', value:
              hasSeriesName(match.seriesName) ? match.seriesName : 'Series name unavailable'),
            if (seriesKey(match) != 'unclassified')
              Align(alignment: Alignment.centerLeft, child: TextButton.icon(
                icon: const Icon(Icons.emoji_events_outlined),
                label: const Text('View tournament'),
                onPressed: () => openTournament(context, SeriesGroup(seriesKey(match),
                  catalog.where((m) => seriesKey(m) == seriesKey(match)))))),

            _InfoRow(icon: Icons.sports_cricket_outlined, title: 'Format', value: match.matchType ?? 'Not available'),
            _InfoRow(icon: Icons.location_on_outlined, title: 'Venue', value: match.venue ?? 'Not available'),
            _InfoRow(icon: Icons.calendar_today_outlined, title: 'Date & time', value: DateFormatter.formatMatchTime(match.matchDate)),
            _InfoRow(icon: Icons.update_rounded, title: 'Last fetch', value:
              match.updatedAt == null ? 'Not available' : DateFormatter.formatUpdatedAt(match.updatedAt)),
            if (match.isStale && match.statusNote?.trim().isNotEmpty == true)
              _InfoRow(icon: Icons.history, title: 'Last provider message (unverified)', value: match.statusNote!),
          ])),
        ],
        if (!mock) Padding(padding: const EdgeInsets.only(top: 18),
          child: Text('Scores may be delayed.', style: TextStyle(color: colors.textMuted, fontSize: 12),
            textAlign: TextAlign.center)),
      ]),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.title, required this.value});
  final IconData icon;
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 21, color: colors.primary),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(color: colors.textMuted, fontSize: 12)),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        ])),
      ]),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({required this.name, this.score, this.overs});
  final String name;
  final String? score;
  final String? overs;
  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(score ?? 'No score', textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
          if (overs != null) Text('$overs overs'),
        ])),
      ]),
    );
  }
}
