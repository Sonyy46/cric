import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/match_model.dart';
import '../../providers/match_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/empty_matches_widget.dart';
import '../../widgets/tournament_section.dart';
import '../match_details/match_details_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final matchState = ref.watch(matchStateProvider);
    final isMock = ref.watch(isMockDataProvider);
    final themeMode = ref.watch(themeModeProvider);
    final groupedMatches = matchState.groupedByTournament;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0,
        title: Row(
          children: [
            Icon(Icons.sports_cricket, color: colors.primary, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'CRICKET LIVE',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  fontSize: 20,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: colors.accent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: colors.accent.withOpacity(0.5)),
              ),
              child: Text(
                isMock ? 'MOCK DATA' : 'API DATA',
                style: GoogleFonts.outfit(
                  color: colors.accent,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<ThemeMode>(
            tooltip: 'Change theme',
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
              color: colors.textSecondary,
            ),
            initialValue: themeMode,
            onSelected: ref.read(themeModeProvider.notifier).setMode,
            itemBuilder: (context) => [
              CheckedPopupMenuItem(
                value: ThemeMode.light,
                checked: themeMode == ThemeMode.light,
                child: const Text('Light'),
              ),
              CheckedPopupMenuItem(
                value: ThemeMode.dark,
                checked: themeMode == ThemeMode.dark,
                child: const Text('Dark'),
              ),
              CheckedPopupMenuItem(
                value: ThemeMode.system,
                checked: themeMode == ThemeMode.system,
                child: const Text('System default'),
              ),
            ],
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: colors.textSecondary),
            tooltip: 'Reload Matches',
            onPressed: () => ref.read(matchStateProvider.notifier).refresh(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips Bar
          _buildFilterBar(context, ref, matchState.filter),
          if (!isMock && matchState.matches.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Text(
                'CricketData • ${matchState.matches.length} matches • ${DateFormatter.formatUpdatedAt(matchState.matches.first.updatedAt)}',
                style: GoogleFonts.outfit(color: colors.textMuted, fontSize: 11),
              ),
            ),

          // Main Match List Area
          Expanded(
            child: RefreshIndicator(
              color: colors.primary,
              backgroundColor: colors.surface,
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
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: colors.surface,
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: MatchFilter.values.map((filter) {
          final isSelected = filter == currentFilter;
          return FilterChip(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (filter == MatchFilter.live) ...[
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? colors.onAccent : colors.liveRed,
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Text(
                  filter.label,
                  style: GoogleFonts.outfit(
                    color: isSelected ? colors.onAccent : colors.textSecondary,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            selected: isSelected,
            selectedColor: colors.accent,
            backgroundColor: colors.surfaceLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: isSelected ? colors.accent : colors.border),
            ),
            showCheckmark: false,
            onSelected: (selected) {
              if (selected) {
                ref.read(matchStateProvider.notifier).setFilter(filter);
              }
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    MatchState state,
    Map<String, List<MatchModel>> groupedMatches,
  ) {
    final colors = AppColors.of(context);
    if (state.isLoading) {
      return Center(
        child: CircularProgressIndicator(color: colors.primary),
      );
    }

    if (state.error != null) {
      return EmptyMatchesWidget(
        message: state.error!,
        onRefresh: () => ref.read(matchStateProvider.notifier).refresh(),
      );
    }

    if (groupedMatches.isEmpty) {
      final message = state.matches.isEmpty && !ref.read(isMockDataProvider)
          ? 'The cricket data server returned no matches.'
          : state.filter == MatchFilter.live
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
