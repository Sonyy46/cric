import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants/app_colors.dart';

class EmptyMatchesWidget extends StatelessWidget {
  final String message;
  final VoidCallback? onRefresh;

  const EmptyMatchesWidget({
    super.key,
    this.message = 'No live matches right now.',
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colors.surfaceLight.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.sports_cricket,
              size: 48,
              color: colors.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: colors.textSecondary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Check back later or switch filter tab',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: colors.textMuted,
              fontSize: 13,
            ),
          ),
          if (onRefresh != null) ...[
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRefresh,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: colors.onAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
              ),
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(
                'Reload Matches',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
}
