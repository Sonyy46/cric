
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/match_browser.dart';
import '../../models/match_model.dart';
import '../../providers/match_provider.dart';
import '../../widgets/cric_ui.dart';
import '../calendar/match_calendar_screen.dart';

class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key});
  @override
  ConsumerState<MatchesScreen> createState() => MatchesScreenState();
}

class MatchesScreenState extends ConsumerState<MatchesScreen> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  MatchBrowserFilter _filter = const MatchBrowserFilter();

  void showStatus(MatchFilter status) {
    setState(() {
      _search.clear();
      _filter = MatchBrowserFilter(status: status);
    });
  }

  void focusSearch() => _focus.requestFocus();

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _openFilters(List<MatchModel> matches) async {
    final selected = await showModalBottomSheet<MatchBrowserFilter>(
      context: context, showDragHandle: true, isScrollControlled: true,
      builder: (_) => _FilterSheet(initial: _filter, formats: availableFormats(matches)),
    );
    if (mounted && selected != null) setState(() => _filter = selected);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(matchStateProvider);
    final colors = AppColors.of(context);
    final matches = _filter.apply(state.matches, query: _search.text);
    return MatchPageList(children: [
      Row(children: [
        Expanded(child: TextField(controller: _search, focusNode: _focus,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search teams, series or venues',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _search.text.isNotEmpty ? IconButton(
              tooltip: 'Clear search', icon: const Icon(Icons.close),
              onPressed: () => setState(_search.clear)) : null,
            filled: true, fillColor: colors.cardBg,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: colors.border))),
        )),
        const SizedBox(width: 8),
        IconButton.filledTonal(tooltip: 'Filters and sort', onPressed: () => _openFilters(state.matches),
          icon: const Icon(Icons.tune_rounded)),
      ]),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => openMatchCalendar(context),
        icon: const Icon(Icons.calendar_month_outlined),
        label: const Text('Match calendar'),
      ),
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: MatchFilter.values.map((status) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(label: Text(status.label), selected: _filter.status == status,
            onSelected: (_) => setState(() => _filter = MatchBrowserFilter(
              status: status, format: _filter.format, sort: _filter.sort))),
        )).toList()),
      ),
      if (_filter.format != null || _filter.sort != MatchSort.recommended)
        Wrap(spacing: 8, children: [
          if (_filter.format != null) InputChip(label: Text(_filter.format!),
            onDeleted: () => setState(() => _filter = MatchBrowserFilter(status: _filter.status, sort: _filter.sort))),
          if (_filter.sort != MatchSort.recommended)
            InputChip(label: Text(_filter.sort == MatchSort.newest ? 'Newest first' : 'Earliest first'),
              onDeleted: () => setState(() => _filter = MatchBrowserFilter(status: _filter.status, format: _filter.format))),
        ]),
      SectionTitle('${matches.length} ${matches.length == 1 ? 'match' : 'matches'}',
        action: 'Reset', onAction: () => showStatus(MatchFilter.all)),
      if (matches.isEmpty && !state.isLoading && state.error == null)
        EmptyPanel(icon: Icons.search_off_rounded,
          title: _filter.status == MatchFilter.live ? 'No confirmed live matches' : 'No matching fixtures',
          message: _filter.status == MatchFilter.live && state.matches.any((m) => m.isStale)
            ? 'Outdated scores are available under Unverified. They are not confirmed live.'
            : 'Try a different team, match status or format.',
          action: _filter.status == MatchFilter.live && state.matches.any((m) => m.isStale)
            ? 'View unverified' : 'Clear filters',
          onAction: () => showStatus(_filter.status == MatchFilter.live && state.matches.any((m) => m.isStale)
            ? MatchFilter.stale : MatchFilter.all)),
      ...matches.map((m) => linkedMatchCard(context, m)),
    ]);
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial, required this.formats});
  final MatchBrowserFilter initial;
  final List<String> formats;
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late MatchFilter status = widget.initial.status;
  late String? format = widget.initial.format;
  late MatchSort sort = widget.initial.sort;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              const Expanded(child: Text('Filter matches', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
              TextButton(onPressed: () => setState(() {
                status = MatchFilter.all; format = null; sort = MatchSort.recommended;
              }), child: const Text('Reset')),
            ]),
            const SectionTitle('Match status'),
            Wrap(spacing: 8, runSpacing: 8, children: MatchFilter.values.map((value) =>
              ChoiceChip(label: Text(value.label), selected: status == value,
                onSelected: (_) => setState(() => status = value))).toList()),
            const SectionTitle('Format'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(label: const Text('All formats'), selected: format == null,
                onSelected: (_) => setState(() => format = null)),
              ...{...widget.formats, if (format != null) format!}.map((value) =>
                ChoiceChip(label: Text(value), selected: format == value,
                  onSelected: (_) => setState(() => format = value))),
            ]),
            const SectionTitle('Sort by'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final value in MatchSort.values) ChoiceChip(
                label: Text(switch (value) {
                  MatchSort.recommended => 'Default',
                  MatchSort.newest => 'Newest first',
                  MatchSort.earliest => 'Earliest first',
                }),
                selected: sort == value, onSelected: (_) => setState(() => sort = value)),
            ]),
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: () => Navigator.pop(context, MatchBrowserFilter(status: status, format: format, sort: sort)),
              child: const Text('Apply filters'))),
          ],
        ),
      ),
    );
  }
}
