
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/team_model.dart';

class TeamScoreWidget extends StatelessWidget {
  const TeamScoreWidget({super.key, required this.team, this.score, this.overs,
    this.isBatting = false, this.awaitingStart = false, this.featured = false});
  final TeamModel team;
  final String? score;
  final String? overs;
  final bool isBatting;
  final bool awaitingStart;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final hasScore = score?.trim().isNotEmpty == true;
    return Row(
      children: [
        Container(
          width: featured ? 44 : 36, height: featured ? 44 : 36,
          decoration: BoxDecoration(
            color: isBatting ? colors.primary.withValues(alpha: .13) : colors.surfaceLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isBatting ? colors.primary.withValues(alpha: .35) : colors.border)),
          alignment: Alignment.center,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: FittedBox(fit: BoxFit.scaleDown,
              child: Text(team.shortName.isEmpty ? '?' : team.shortName,
                style: TextStyle(color: isBatting ? colors.primary : colors.textSecondary,
                  fontWeight: FontWeight.w800, fontSize: 12))),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(team.name, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: colors.textPrimary)),
          if (isBatting) Text('Batting', style: TextStyle(color: colors.primary, fontSize: 11)),
        ])),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 115),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(hasScore ? score! : awaitingStart ? '—' : 'No score',
              style: TextStyle(fontSize: hasScore ? (featured ? 23 : 18) : 12,
                fontWeight: FontWeight.w700, color: hasScore ? colors.textPrimary : colors.textMuted), textAlign: TextAlign.end),
            if (hasScore && overs?.isNotEmpty == true)
              Text('${overs!} ov', style: TextStyle(color: colors.textMuted, fontSize: 11)),
          ]),
        ),
      ],
    );
  }
}
