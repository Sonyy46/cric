
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/favourites_provider.dart';
import '../../providers/match_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/cric_ui.dart';

String themeLabel(ThemeMode mode) => switch (mode) {
  ThemeMode.system => 'Use device settings',
  ThemeMode.light => 'Light',
  ThemeMode.dark => 'Dark',
};

Future<void> showAppearanceSheet(BuildContext context, WidgetRef ref) async {
  final mode = await showModalBottomSheet<ThemeMode>(
    context: context, showDragHandle: true,
    builder: (context) => Consumer(builder: (context, sheetRef, _) {
      final selected = sheetRef.watch(themeModeProvider);
      return SafeArea(child: SingleChildScrollView(
        child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Choose appearance', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              for (final mode in [ThemeMode.light, ThemeMode.dark, ThemeMode.system])
                ListTile(
                  leading: Icon(switch (mode) {
                    ThemeMode.light => Icons.light_mode_outlined,
                    ThemeMode.dark => Icons.dark_mode_outlined,
                    ThemeMode.system => Icons.phone_android_rounded,
                  }),
                  title: Text(themeLabel(mode)), selected: selected == mode,
                  trailing: selected == mode ? const Icon(Icons.check_circle_rounded) : const Icon(Icons.circle_outlined),
                  onTap: () => Navigator.pop(context, mode),
                ),
            ]),
        ),
      ));
    }),
  );
  if (mode != null && context.mounted) {
    try {
      await ref.read(themeModeProvider.notifier).setMode(mode);
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Theme changed for this session; device storage was unavailable.')));
    }
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(themeModeProvider);
    final saved = ref.watch(favouritesProvider);
    final mock = ref.watch(isMockDataProvider);
    final state = ref.watch(matchStateProvider);
    final colors = AppColors.of(context);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 28), children: [
      ContentPanel(child: Row(children: [
        Container(width: 52, height: 52, decoration: BoxDecoration(
          color: colors.primary, borderRadius: BorderRadius.circular(16)),
          child: Icon(Icons.sports_cricket_rounded, color: colors.onPrimary, size: 30)),
        const SizedBox(width: 14),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('CricLive', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
          Text('Cricket scores, fixtures & results'),
        ])),
      ])),
      const SectionTitle('Preferences'),
      ContentPanel(padding: EdgeInsets.zero, child: Column(children: [
        ListTile(leading: const Icon(Icons.palette_outlined), title: const Text('Appearance'),
          subtitle: Text(themeLabel(theme)), trailing: const Icon(Icons.chevron_right),
          onTap: () => showAppearanceSheet(context, ref)),
        Divider(height: 1, indent: 56, color: colors.border),
        ListTile(leading: const Icon(Icons.bookmark_border), title: const Text('Clear saved matches'),
          subtitle: Text('${saved.length} saved on this device'),
          enabled: saved.isNotEmpty, trailing: const Icon(Icons.chevron_right),
          onTap: saved.isEmpty ? null : () async {
            if (await confirmClearFavourites(context) && context.mounted) {
              await ref.read(favouritesProvider.notifier).clear();
            }
          }),
      ])),
      const SectionTitle('Scores & updates'),
      ContentPanel(padding: EdgeInsets.zero, child: Column(children: [
        ListTile(leading: const Icon(Icons.refresh_rounded), title: const Text('Refresh matches'),
          subtitle: Text(state.isLoading ? 'Refreshing…' : '${state.matches.length} matches loaded'),
          trailing: state.isLoading ? const SizedBox(width: 20, height: 20,
            child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.chevron_right),
          enabled: !state.isLoading,
          onTap: state.isLoading ? null : ref.read(matchStateProvider.notifier).refresh),
        Divider(height: 1, indent: 56, color: colors.border),
        ListTile(leading: const Icon(Icons.info_outline), title: const Text('About score updates'),
          subtitle: Text(mock ? 'Sample data' : 'Provider & refresh information'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showModalBottomSheet<void>(context: context, showDragHandle: true,
            builder: (context) => SafeArea(child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Score updates', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
                const SizedBox(height: 12),
                Text(mock ? 'This run uses fictional demo matches. Configure the cricket proxy to receive real scores.'
                  : 'Scores are supplied by CricketData through your cricket proxy. The proxy caches responses to conserve the free API quota, so scores may be delayed.'),
                const SizedBox(height: 16),
                const Text('The match feed may not include every competition, full player scorecards, or ball-by-ball commentary.'),
                const SizedBox(height: 20),
                SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(context),
                  child: const Text('Got it'))),
              ]),
            ))),
        ),
      ])),
      const SectionTitle('About'),
      ContentPanel(padding: EdgeInsets.zero, child: ListTile(
        leading: const Icon(Icons.sports_cricket_outlined), title: const Text('About CricLive'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showDialog<void>(context: context, builder: (context) => AlertDialog(
          icon: const Icon(Icons.sports_cricket_rounded),
          title: const Text('CricLive'),
          content: const Text('A cricket companion for browsing match scores, following fixtures and saving your favourites.'),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
        )),
      )),
    ]);
  }
}
