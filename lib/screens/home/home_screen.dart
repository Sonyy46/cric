import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../models/match_model.dart';
import '../../providers/match_provider.dart';
import '../../widgets/empty_matches_widget.dart';
import '../../widgets/live_badge.dart';
import '../../widgets/tournament_section.dart';
import '../match_details/match_details_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchState = ref.watch(matchStateProvider);
    final groupedMatches = matchState.groupedByTournament;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Row(
          children: [
            const Icon(Icons.sports_cricket, color: AppColors.primary, size: 24),
            const SizedBox(width: 8),
            Text(
              'CRICKET LIVE',
              style: GoogleFonts.outfit(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
                fontSize: 20,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.accent.withOpacity(0.5)),
              ),
              child: Text(
                'MOCK DATA',
                style: GoogleFonts.outfit(
                  color: AppColors.accent,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
            tooltip: 'Reload Matches',
            onPressed: () => ref.read(matchStateProvider.notifier).refresh(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips Bar
          _buildFilterBar(context, ref, matchState.filter),

          // Main Match List Area
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              onRefresh: () => ref.read(matchStateProvider.notifier).refresh(),
              child: _buildContent(context, ref, matchState, groupedMatches),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(
      BuildContext context, WidgetRef ref, MatchFilter currentFilter) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: AppColors.surface,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: MatchFilter.values.map((filter) {
            final isSelected = filter == currentFilter;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (filter == MatchFilter.live) ...[
                      const LiveBadge(isAnimated: true),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      filter.label,
                      style: GoogleFonts.outfit(
                        color: isSelected
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                selected: isSelected,
                selectedColor: AppColors.accent,
                backgroundColor: AppColors.surfaceLight,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected ? AppColors.accent : AppColors.border,
                  ),
                ),
                showCheckmark: false,
                onSelected: (selected) {
                  if (selected) {
                    ref.read(matchStateProvider.notifier).setFilter(filter);
                  }
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    MatchState state,
    Map<String, List<MatchModel>> groupedMatches,
  ) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.error != null) {
      return EmptyMatchesWidget(
        message: state.error!,
        onRefresh: () => ref.read(matchStateProvider.notifier).refresh(),
      );
    }

    if (groupedMatches.isEmpty) {
      final message = state.filter == MatchFilter.live
          ? 'No live matches right now.'
          : 'No matches found for ${state.filter.label} filter.';
      return EmptyMatchesWidget(
        message: message,
        onRefresh: () => ref.read(matchStateProvider.notifier).refresh(),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: groupedMatches.length,
      itemBuilder: (context, index) {
        final tournamentName = groupedMatches.keys.elementAt(index);
        final matches = groupedMatches[tournamentName]!;
        return TournamentSection(
          tournamentName: tournamentName,
          matches: matches,
          onMatchTap: (match) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MatchDetailsScreen(matchId: match.matchId),
              ),
            );
          },
        );
      },
    );
  }
}
