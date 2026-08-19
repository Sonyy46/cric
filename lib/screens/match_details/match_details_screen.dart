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
    final matchState = ref.watch(matchStateProvider);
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          match.seriesName,
          style: GoogleFonts.outfit(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Phase 1 Mock Data Warning Banner
            Container(
              width: double.infinity,
              color: AppColors.accent.withOpacity(0.15),
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.info_outline,
                      color: AppColors.accent, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'PHASE 1 DEMO MODE — Mock Cricket Scorecard',
                    style: GoogleFonts.outfit(
                      color: AppColors.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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
                  _buildMainScorecardCard(match),

                  const SizedBox(height: 16),

                  // Recent Balls Tracker (if available)
                  if (match.recentBalls != null &&
                      match.recentBalls!.isNotEmpty)
                    _buildRecentBallsCard(match.recentBalls!),

                  const SizedBox(height: 16),

                  // Match Details Info Card (Venue, Format, Date)
                  _buildMatchInfoCard(match),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainScorecardCard(MatchModel match) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: match.isLive
              ? AppColors.liveRed.withOpacity(0.4)
              : AppColors.border,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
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
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  match.matchType ?? 'CRICKET MATCH',
                  style: GoogleFonts.outfit(
                    color: AppColors.textSecondary,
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
                        ? AppColors.completedGray
                        : AppColors.upcomingAmber,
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
                    ? AppColors.primary.withOpacity(0.1)
                    : AppColors.surfaceLight.withOpacity(0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: match.isLive
                      ? AppColors.primary.withOpacity(0.3)
                      : AppColors.border,
                ),
              ),
              child: Text(
                match.statusNote!,
                style: GoogleFonts.outfit(
                  color: match.isLive
                      ? AppColors.primary
                      : AppColors.textSecondary,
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

  Widget _buildRecentBallsCard(List<String> balls) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'RECENT OVER',
            style: GoogleFonts.outfit(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: balls.map((ball) {
              final isWicket = ball == 'W';
              final isBoundary = ball == '4' || ball == '6';
              return Container(
                margin: const EdgeInsets.only(right: 8),
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isWicket
                      ? AppColors.liveRed
                      : (isBoundary
                          ? AppColors.primary
                          : AppColors.surfaceLight),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    ball,
                    style: GoogleFonts.outfit(
                      color: (isWicket || isBoundary)
                          ? Colors.black
                          : Colors.white,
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

  Widget _buildMatchInfoCard(MatchModel match) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'MATCH INFORMATION',
            style: GoogleFonts.outfit(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          _buildInfoRow('Series', match.seriesName),
          _buildInfoRow('Venue', match.venue ?? 'N/A'),
          _buildInfoRow('Match Date', DateFormatter.formatMatchTime(match.matchDate)),
          _buildInfoRow('Last Updated', DateFormatter.formatUpdatedAt(match.updatedAt)),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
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
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.outfit(
                color: AppColors.textPrimary,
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
