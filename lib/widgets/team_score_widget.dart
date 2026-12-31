import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants/app_colors.dart';
import '../models/team_model.dart';

class TeamScoreWidget extends StatelessWidget {
  final TeamModel team;
  final String? score;
  final String? overs;
  final bool isBatting;

  const TeamScoreWidget({
    super.key,
    required this.team,
    this.score,
    this.overs,
    this.isBatting = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final hasScore = score != null && score!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          // Team Avatar Badge
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isBatting
                    ? [colors.accent, colors.primary]
                    : [colors.surfaceLight, colors.border],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: isBatting
                  ? [
                      BoxShadow(
                        color: colors.primary.withOpacity(0.3),
                        blurRadius: 6,
                        spreadRadius: 1,
                      )
                    ]
                  : null,
            ),
            child: Center(
              child: Text(
                team.shortName.substring(
                    0, team.shortName.length > 3 ? 3 : team.shortName.length),
                style: GoogleFonts.outfit(
                  color: isBatting ? colors.onPrimary : colors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Team Name & Batting Indicator
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    team.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      color: isBatting
                          ? colors.textPrimary
                          : colors.textSecondary,
                      fontWeight:
                          isBatting ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                ),
                if (isBatting) ...[
                  const SizedBox(width: 6),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'batting',
                    style: GoogleFonts.outfit(
                      color: colors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Score and Overs
          if (hasScore) ...[
            Text(
              score!,
              style: GoogleFonts.outfit(
                color: isBatting
                    ? colors.textPrimary
                    : colors.textSecondary,
                fontWeight: isBatting ? FontWeight.bold : FontWeight.w600,
                fontSize: 16,
              ),
            ),
            if (overs != null && overs!.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                '($overs)',
                style: GoogleFonts.outfit(
                  color: colors.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ] else ...[
            Text(
              'Yet to bat',
              style: GoogleFonts.outfit(
                color: colors.textMuted,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
