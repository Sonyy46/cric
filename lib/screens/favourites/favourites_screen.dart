
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/favourites_provider.dart';
import '../../providers/match_provider.dart';
import '../../providers/match_history_provider.dart';
import '../../widgets/cric_ui.dart';

class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key, required this.onBrowse});
  final VoidCallback onBrowse;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(favouritesProvider);
    final state = ref.watch(matchStateProvider);
    final matches = ref.watch(matchCatalogProvider).where((m) => saved.contains(m.matchId)).toList();
    final unavailable = saved.length - matches.length;
    final colors = AppColors.of(context);
    return MatchPageList(children: [
      Text('Your watchlist', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: colors.textPrimary)),
      const SizedBox(height: 5),
      Text('Save the matches you want to follow.', style: TextStyle(color: colors.textMuted)),
      SectionTitle('${saved.length} saved', action: saved.isEmpty ? null : 'Clear all',
        onAction: () async {
          final confirmed = await confirmClearFavourites(context);
          if (context.mounted && confirmed) await ref.read(favouritesProvider.notifier).clear();
        }),
      if (saved.isEmpty)
        EmptyPanel(icon: Icons.bookmark_add_outlined, title: 'Build your watchlist',
          message: 'Tap the bookmark on any match card to keep it here.',
          action: 'Browse matches', onAction: onBrowse),
      ...matches.map((match) => linkedMatchCard(context, match)),
      if (unavailable > 0 && !state.isLoading)
        EmptyPanel(icon: Icons.history_rounded, title: '$unavailable saved ${unavailable == 1 ? 'match is' : 'matches are'} outside the feed',
          message: 'They remain saved and will reappear here if the provider includes them again.'),
    ]);
  }
}
