import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/match_model.dart';
import '../../models/team_model.dart';
import '../../providers/match_provider.dart';
import '../../widgets/live_badge.dart';
import '../../widgets/team_score_widget.dart';

class MatchDetailsScreen extends ConsumerWidget {
  final String matchId;

  const MatchDetailsScreen({
    super.key,
    required this.matchId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final matchState = ref.watch(matchStateProvider);
    final isMock = ref.watch(isMockDataProvider);
    final match = matchState.matches.firstWhere(
      (m) => m.matchId == matchId,
      orElse: () => MatchModel(
        matchId: matchId,
        seriesId: '',
        seriesName: 'Unknown Series',
        team1: const TeamModel(name: 'Team 1', shortName: 'T1'),
        team2: const TeamModel(name: 'Team 2', shortName: 'T2'),
        status: MatchStatus.upcoming,
      ),
    );

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          match.seriesName,
          style: GoogleFonts.outfit(
            color: colors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Identify the actual source; never describe mock data as live.
            Container(
              width: double.infinity,
              color: colors.accent.withOpacity(0.15),
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline,
                      color: colors.accent, size: 16),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isMock
                          ? 'PHASE 1 DEMO MODE — Mock Cricket Scorecard'
                          : 'CricketData scores may be delayed',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        color: colors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Main Scorecard Header Card
                  _buildMainScorecardCard(context, match),

                  const SizedBox(height: 16),

                  // Recent Balls Tracker (if available)
                  if (match.recentBalls != null &&
                      match.recentBalls!.isNotEmpty)
                    _buildRecentBallsCard(context, match.recentBalls!),

                  const SizedBox(height: 16),

                  // Match Details Info Card (Venue, Format, Date)
                  _buildMatchInfoCard(context, match),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainScorecardCard(BuildContext context, MatchModel match) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: match.isLive
              ? colors.liveRed.withOpacity(0.4)
              : colors.border,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.surfaceLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  match.matchType ?? 'CRICKET MATCH',
                  style: GoogleFonts.outfit(
                    color: colors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (match.isLive)
                const LiveBadge()
              else
                Text(
                  match.status.name.toUpperCase(),
                  style: GoogleFonts.outfit(
                    color: match.isCompleted
                        ? colors.completedGray
                        : colors.upcomingAmber,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Team 1 Row
          TeamScoreWidget(
            team: match.team1,
            score: match.team1Score,
            overs: match.team1Overs,
            isBatting: match.isTeam1Batting,
          ),
          const SizedBox(height: 8),

          // Team 2 Row
          TeamScoreWidget(
            team: match.team2,
            score: match.team2Score,
            overs: match.team2Overs,
            isBatting: match.isTeam2Batting,
          ),

          if (match.statusNote != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: match.isLive
                    ? colors.primary.withOpacity(0.1)
                    : colors.surfaceLight.withOpacity(0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: match.isLive
                      ? colors.primary.withOpacity(0.3)
                      : colors.border,
                ),
              ),
              child: Text(
                match.statusNote!,
                style: GoogleFonts.outfit(
                  color: match.isLive
                      ? colors.primary
                      : colors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRecentBallsCard(BuildContext context, List<String> balls) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'RECENT OVER',
            style: GoogleFonts.outfit(
              color: colors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: balls.map((ball) {
              final isWicket = ball == 'W';
              final isBoundary = ball == '4' || ball == '6';
              return Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isWicket
                      ? colors.liveRed
                      : (isBoundary
                          ? colors.primary
                          : colors.surfaceLight),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    ball,
                    style: GoogleFonts.outfit(
                      color: isWicket
                          ? colors.onLive
                          : isBoundary
                              ? colors.onPrimary
                              : colors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMatchInfoCard(BuildContext context, MatchModel match) {
    final colors = AppColors.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'MATCH INFORMATION',
            style: GoogleFonts.outfit(
              color: colors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          _buildInfoRow(context, 'Series', match.seriesName),
          _buildInfoRow(context, 'Venue', match.venue ?? 'N/A'),
          _buildInfoRow(context, 'Match Date', DateFormatter.formatMatchTime(match.matchDate)),
          _buildInfoRow(context, 'Last fetched', DateFormatter.formatUpdatedAt(match.updatedAt)),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: GoogleFonts.outfit(
                color: colors.textMuted,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.outfit(
                color: colors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
