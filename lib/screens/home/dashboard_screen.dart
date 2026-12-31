
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/match_browser.dart';
import '../../providers/match_provider.dart';
import '../../widgets/cric_ui.dart';
import '../../features/local_cricket/screens/cloud_account_screen.dart';
import '../calendar/match_calendar_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, required this.onBrowse, required this.onExplore});
  final ValueChanged<MatchFilter> onBrowse;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(matchStateProvider);
    final colors = AppColors.of(context);
    final live = state.matches.where((m) => m.isLive).toList();
    final upcoming = state.matches.where((m) => m.isUpcoming).toList()
      ..sort((a, b) => (a.matchDate ?? DateTime(9999)).compareTo(b.matchDate ?? DateTime(9999)));
    final results = state.matches.where((m) => m.isCompleted).toList()
      ..sort((a, b) => (b.matchDate ?? DateTime(0)).compareTo(a.matchDate ?? DateTime(0)));
    final unverified = state.matches.where((m) => m.isStale).toList();
    final featured = live.isNotEmpty ? live.first : upcoming.isNotEmpty ? upcoming.first :
      results.isNotEmpty ? results.first : null;
    final updated = DateFormatter.formatUpdatedAt(newestMatchUpdate(state.matches));
    final formats = availableFormats(state.matches);
    return MatchPageList(children: [
      const SizedBox(height: 2),
      Row(children: [
        Expanded(child: Text('Match centre', style: TextStyle(fontSize: 29,
          fontWeight: FontWeight.w800, color: colors.textPrimary))),
        IconButton.filledTonal(tooltip: 'Match calendar', icon: const Icon(Icons.calendar_month_outlined),
          onPressed: () => openMatchCalendar(context)),
      ]),
      const SizedBox(height: 4),
      Text(updated.isEmpty ? 'Follow the action, fixtures and results' :
        '${state.matches.length} available matches · $updated',
        style: TextStyle(color: colors.textMuted, fontSize: 12)),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(child: _OverviewTile(count: live.length, label: 'Live', icon: Icons.sensors_rounded,
          color: colors.liveRed, onTap: () => onBrowse(MatchFilter.live))),
        const SizedBox(width: 8),
        Expanded(child: _OverviewTile(count: upcoming.length, label: 'Upcoming', icon: Icons.schedule_rounded,
          color: colors.upcomingAmber, onTap: () => onBrowse(MatchFilter.upcoming))),
        const SizedBox(width: 8),
        Expanded(child: _OverviewTile(count: results.length, label: 'Results', icon: Icons.check_circle_outline,
          color: colors.primary, onTap: () => onBrowse(MatchFilter.completed))),
      ]),
      const SizedBox(height: 14),
      ContentPanel(padding: const EdgeInsets.all(0), child: ListTile(
        onTap: () => openLocalCricket(context),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(backgroundColor: colors.surfaceLight,
          child: Icon(Icons.groups_outlined, color: colors.primary)),
        title: const Text('Local cricket', style: TextStyle(fontWeight: FontWeight.w800)),
        subtitle: const Text('Create teams and manage players'),
        trailing: const Icon(Icons.chevron_right),
      )),
      if (featured != null) ...[
        SectionTitle(live.isNotEmpty ? 'Live now' : upcoming.isNotEmpty ? 'Next match' : 'Latest result',
          action: 'All matches', onAction: () => onBrowse(MatchFilter.all)),
        linkedMatchCard(context, featured, featured: true),
      ] else if (!state.isLoading && state.error == null && unverified.isEmpty)
        EmptyPanel(icon: Icons.sports_cricket, title: 'No matches available',
          message: 'Pull down to refresh or check back later.', action: 'Refresh',
          onAction: ref.read(matchStateProvider.notifier).refresh),
      if (live.length > 1) ...[
        SectionTitle('More live matches', action: 'See all', onAction: () => onBrowse(MatchFilter.live)),
        ...live.skip(1).take(2).map((m) => linkedMatchCard(context, m)),
      ],
      if (upcoming.any((m) => m.matchId != featured?.matchId)) ...[
        SectionTitle('Upcoming fixtures', action: 'See all', onAction: () => onBrowse(MatchFilter.upcoming)),
        ...upcoming.where((m) => m.matchId != featured?.matchId).take(2)
          .map((m) => linkedMatchCard(context, m)),
      ],
      if (results.any((m) => m.matchId != featured?.matchId)) ...[
        SectionTitle('Recent results', action: 'See all', onAction: () => onBrowse(MatchFilter.completed)),
        ...results.where((m) => m.matchId != featured?.matchId).take(2)
          .map((m) => linkedMatchCard(context, m)),
      ],
      if (unverified.isNotEmpty) ...[
        SectionTitle('Unverified matches', action: 'See all', onAction: () => onBrowse(MatchFilter.stale)),
        ...unverified.take(2).map((m) => linkedMatchCard(context, m)),
      ],
      if (formats.isNotEmpty) ...[
        SectionTitle('Explore cricket', action: 'Explore', onAction: onExplore),
        ContentPanel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${formats.length} match formats in the current feed',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: formats.map((format) =>
            Chip(label: Text(format))).toList()),
          const SizedBox(height: 8),
          TextButton.icon(onPressed: onExplore, icon: const Icon(Icons.explore_outlined),
            label: const Text('Browse teams and series')),
        ])),
      ],
      const SizedBox(height: 6),
      if (!ref.watch(isMockDataProvider))
        Text('Scores may be delayed. Pull down to refresh.',
          style: TextStyle(color: colors.textMuted, fontSize: 12), textAlign: TextAlign.center),
    ]);
  }
}

class _OverviewTile extends StatelessWidget {
  const _OverviewTile({required this.count, required this.label, required this.icon,
    required this.color, required this.onTap});
  final int count;
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text('$count', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 26)),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.textSecondary, fontWeight: FontWeight.w600, fontSize: 12)),
        ]),
      )),
    );
  }
}
