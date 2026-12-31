import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants/app_colors.dart';
import '../models/match_model.dart';
import 'match_card.dart';

class TournamentSection extends StatelessWidget {
  final String tournamentName;
  final List<MatchModel> matches;
  final void Function(MatchModel match) onMatchTap;

  const TournamentSection({
    super.key,
    required this.tournamentName,
    required this.matches,
    required this.onMatchTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Tournament Header
        Padding(
          padding: const EdgeInsets.only(left: 4, right: 4, top: 12, bottom: 8),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tournamentName.toUpperCase(),
                  style: GoogleFonts.outfit(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.surfaceLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${matches.length} ${matches.length == 1 ? 'match' : 'matches'}',
                  style: GoogleFonts.outfit(
                    color: colors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        // List of Matches in this Tournament
        ...matches.map(
          (match) => MatchCard(
            match: match,
            onTap: () => onMatchTap(match),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
