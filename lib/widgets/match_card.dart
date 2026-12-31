
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/date_formatter.dart';
import '../models/match_model.dart';
import '../providers/favourites_provider.dart';
import 'team_score_widget.dart';

class MatchStatusPill extends StatelessWidget {
  const MatchStatusPill({super.key, required this.match});
  final MatchModel match;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = match.isLive ? colors.liveRed :
        match.isCompleted ? colors.completedGray : colors.upcomingAmber;
    return DecoratedBox(
      decoration: BoxDecoration(color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (match.isLive) ...[
            Container(width: 7, height: 7, decoration: BoxDecoration(
              color: color, shape: BoxShape.circle)),
            const SizedBox(width: 5),
          ],
          Text(match.isLive ? 'LIVE' : match.isCompleted ? 'RESULT' : match.isStale ? 'UNVERIFIED' : 'UPCOMING',
              style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 10,
              letterSpacing: .4)),
        ]),
      ),
    );
  }
}

class FavouriteButton extends ConsumerWidget {
  const FavouriteButton({super.key, required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(favouritesProvider).contains(matchId);
    return IconButton(
      tooltip: saved ? 'Remove favourite' : 'Save match',
      icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border_rounded,
        color: saved ? AppColors.of(context).primary : null),
      onPressed: matchId.isEmpty ? null : () async {
        try {
          await ref.read(favouritesProvider.notifier).toggle(matchId);
        } catch (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Saved for this session; device storage was unavailable.')));
          }
        }
      },
    );
  }
}

class MatchCard extends StatelessWidget {
  const MatchCard({super.key, required this.match, this.onTap, this.featured = false, this.showBookmark = true});
  final MatchModel match;
  final VoidCallback? onTap;
  final bool featured;
  final bool showBookmark;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: featured ? Color.alphaBlend(colors.primary.withValues(alpha: .055), colors.cardBg)
          : colors.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: featured ? colors.primary.withValues(alpha: .46) : colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 12, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                MatchStatusPill(match: match),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    match.matchType?.toUpperCase() ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.textMuted, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
                if (showBookmark) FavouriteButton(matchId: match.matchId) else const SizedBox(height: 36),
              ]),
              Text(match.seriesName, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.textPrimary, fontWeight: FontWeight.w700,
                  fontSize: featured ? 17 : 14)),
              const SizedBox(height: 5),
              Text(match.isUpcoming ? DateFormatter.formatMatchTime(match.matchDate)
                : (match.venue ?? DateFormatter.formatMatchTime(match.matchDate)),
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.textMuted, fontSize: 12)),
              if (match.isStale && match.matchDate != null) ...[
                const SizedBox(height: 5),
                Text(DateFormatter.formatMatchTime(match.matchDate), style: TextStyle(color: colors.textMuted, fontSize: 12)),
              ],
              const SizedBox(height: 14),
              TeamScoreWidget(team: match.team1, score: match.team1Score,
                overs: match.team1Overs, isBatting: match.isTeam1Batting,
                awaitingStart: match.isUpcoming, featured: featured),
              const SizedBox(height: 10),
              TeamScoreWidget(team: match.team2, score: match.team2Score,
                overs: match.team2Overs, isBatting: match.isTeam2Batting,
                awaitingStart: match.isUpcoming, featured: featured),
              const SizedBox(height: 14),
              Divider(height: 1, color: colors.border),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: Text(
                  match.displayStatusNote,
                  style: TextStyle(color: match.isLive ? colors.primary : match.isStale ? colors.upcomingAmber : colors.textSecondary,
                    fontSize: 13, fontWeight: FontWeight.w600))),
                if (onTap != null) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_ios_rounded, size: 13, color: colors.textMuted),
                ],
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
