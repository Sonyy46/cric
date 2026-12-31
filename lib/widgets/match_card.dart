import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/date_formatter.dart';
import '../models/match_model.dart';
import 'live_badge.dart';
import 'team_score_widget.dart';

class MatchCard extends StatelessWidget {
  final MatchModel match;
  final VoidCallback? onTap;

  const MatchCard({
    super.key,
    required this.match,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: match.isLive
              ? colors.liveRed.withOpacity(0.3)
              : colors.border,
          width: match.isLive ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Row: Match format / Venue / Status
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          if (match.matchType != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: colors.surfaceLight,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                match.matchType!,
                                style: GoogleFonts.outfit(
                                  color: colors.textSecondary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          if (match.venue != null)
                            Flexible(
                              child: Text(
                                match.venue!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  color: colors.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusWidget(context, match),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(color: colors.border, height: 1),
                const SizedBox(height: 12),

                // Team 1 Score
                TeamScoreWidget(
                  team: match.team1,
                  score: match.team1Score,
                  overs: match.team1Overs,
                  isBatting: match.isTeam1Batting,
                ),

                const SizedBox(height: 6),

                // Team 2 Score
                TeamScoreWidget(
                  team: match.team2,
                  score: match.team2Score,
                  overs: match.team2Overs,
                  isBatting: match.isTeam2Batting,
                ),

                // Status note / result banner
                if (match.statusNote != null &&
                    match.statusNote!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: match.isLive
                          ? colors.primary.withOpacity(0.08)
                          : colors.surfaceLight.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      match.statusNote!,
                      style: GoogleFonts.outfit(
                        color: match.isLive
                            ? colors.primary
                            : colors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusWidget(BuildContext context, MatchModel match) {
    final colors = AppColors.of(context);
    if (match.isLive) {
      return const LiveBadge();
    } else if (match.isCompleted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: colors.completedGray.withOpacity(0.2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          'COMPLETED',
          style: GoogleFonts.outfit(
            color: colors.completedGray,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: colors.upcomingAmber.withOpacity(0.2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          DateFormatter.formatShortTime(match.matchDate),
          style: GoogleFonts.outfit(
            color: colors.upcomingAmber,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
  }
}
