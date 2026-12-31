
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../models/match_model.dart';
import '../providers/match_provider.dart';
import '../screens/match_details/match_details_screen.dart';
import 'match_card.dart';

class ContentPanel extends StatelessWidget {
  const ContentPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(width: double.infinity, child: Padding(
        padding: padding, child: child,
      )),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 10),
      child: Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
        if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
      ]),
    );
  }
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({super.key, required this.icon, required this.title, required this.message,
    this.action, this.onAction});
  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ContentPanel(child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 22),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(radius: 28, backgroundColor: colors.surfaceLight,
          child: Icon(icon, size: 28, color: colors.primary)),
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 7),
        Text(message, textAlign: TextAlign.center, style: TextStyle(color: colors.textMuted)),
        if (action != null) ...[
          const SizedBox(height: 16),
          FilledButton(onPressed: onAction, child: Text(action!)),
        ],
      ]),
    ));
  }
}

class MatchPageList extends ConsumerWidget {
  const MatchPageList({super.key, required this.children, this.controller});
  final List<Widget> children;
  final ScrollController? controller;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(matchStateProvider);
    return RefreshIndicator(
      onRefresh: ref.read(matchStateProvider.notifier).refresh,
      child: ListView(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          if (state.isLoading) const Padding(
            padding: EdgeInsets.only(bottom: 12), child: LinearProgressIndicator()),
          if (state.error != null)
            Padding(padding: const EdgeInsets.only(bottom: 12),
              child: EmptyPanel(icon: Icons.cloud_off_outlined, title: 'Scores could not be refreshed',
                message: state.matches.isEmpty ? 'Check your connection and try again.'
                  : 'Showing the last available scores.',
                action: 'Try again', onAction: ref.read(matchStateProvider.notifier).refresh)),
          ...children,
        ],
      ),
    );
  }
}

void openMatch(BuildContext context, MatchModel match) {
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => MatchDetailsScreen(matchId: match.matchId, initialMatch: match)));
}

Widget linkedMatchCard(BuildContext context, MatchModel match, {bool featured = false}) =>
  MatchCard(match: match, featured: featured, onTap: () => openMatch(context, match));

Future<bool> confirmClearFavourites(BuildContext context) async {
  return await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.bookmark_remove_outlined),
      title: const Text('Remove all saved matches?'),
      content: const Text('This clears your favourites on this device. You can save matches again anytime.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove all')),
      ],
    ),
  ) ?? false;
}
