
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/match_catalog.dart';
import '../../models/match_model.dart';
import '../../providers/match_history_provider.dart';
import '../../providers/match_provider.dart';
import '../../widgets/catalog_widgets.dart';
import '../../widgets/cric_ui.dart';

void openMatchCalendar(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MatchCalendarScreen()));
}

class MatchCalendarScreen extends ConsumerStatefulWidget {
  const MatchCalendarScreen({super.key});
  @override
  ConsumerState<MatchCalendarScreen> createState() => _MatchCalendarScreenState();
}

class _MatchCalendarScreenState extends ConsumerState<MatchCalendarScreen> {
  DateTime? _selected;
  DateTime? _month;
  MatchFilter _filter = MatchFilter.all;
  bool _showUndated = false;

  void _moveMonth(int delta, Map<DateTime, List<MatchModel>> byDay) {
    final current = _month!;
    final target = DateTime(current.year, current.month + delta);
    final dates = byDay.keys.where((date) => date.year == target.year && date.month == target.month).toList()
      ..sort();
    setState(() {
      _month = target;
      _selected = dates.firstOrNull ?? target;
      _showUndated = false;
    });
  }

  void _today() {
    final today = localDay(DateTime.now());
    setState(() {
      _selected = today;
      _month = DateTime(today.year, today.month);
      _showUndated = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(matchStateProvider);
    final catalog = ref.watch(matchCatalogProvider);
    final byDay = matchesByDay(catalog);
    // If the first fetch is still pending, use today for now and select the
    // closest available day after the feed arrives unless the user interacted.
    final selected = _selected ?? initialCalendarDay(catalog, DateTime.now());
    final month = _month ?? DateTime(selected.year, selected.month);
    final dayMatches = byDay[selected] ?? const <MatchModel>[];
    final undated = catalog.where((m) => m.matchDate == null).toList();
    final matches = catalogFilteredMatches(_showUndated ? undated : dayMatches, _filter);
    final colors = AppColors.of(context);
    final today = localDay(DateTime.now());
    final dateLabel = DateFormat('EEE, d MMM yyyy').format(selected);
    return Scaffold(
      appBar: AppBar(title: const Text('Match calendar'), actions: [
        TextButton(onPressed: _today, child: const Text('Today')),
        const SizedBox(width: 8),
      ]),
      body: MatchPageList(children: [
        const CatalogScopeNote(),
        const SizedBox(height: 12),
        ContentPanel(padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
          child: Column(children: [
            Row(children: [
              IconButton(tooltip: 'Previous month', icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () {
                  _month ??= month;
                  _moveMonth(-1, byDay);
                }),
              Expanded(child: Text(DateFormat('MMMM yyyy').format(month), textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
              IconButton(tooltip: 'Next month', icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () {
                  _month ??= month;
                  _moveMonth(1, byDay);
                }),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              for (final weekday in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                Expanded(child: Center(child: Text(weekday,
                  style: TextStyle(color: colors.textMuted, fontWeight: FontWeight.w600, fontSize: 12)))),
            ]),
            const SizedBox(height: 6),
            _MonthGrid(month: month, selected: selected, today: today, byDay: byDay,
              onSelect: (date) => setState(() {
                _selected = date;
                _month = month;
                _showUndated = false;
              })),
            const SizedBox(height: 8),
            Wrap(alignment: WrapAlignment.center, spacing: 14, runSpacing: 6, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 7, height: 7, decoration: BoxDecoration(color: colors.liveRed, shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Flexible(child: Text('Live match', style: TextStyle(fontSize: 11, color: colors.textMuted))),
              ]),
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 7, height: 7, decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Flexible(child: Text('Fixtures / results', style: TextStyle(fontSize: 11, color: colors.textMuted))),
              ]),
            ]),
          ]),
        ),
        if (undated.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 8), child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() {
                _showUndated = !_showUndated;
                _selected = selected;
                _month = month;
              }),
              icon: const Icon(Icons.event_note_outlined),
              label: Text(_showUndated ? 'Back to selected date' : 'Undated matches (${undated.length})'),
            ),
          )),
        SectionTitle(_showUndated ? 'Undated matches' : dateLabel),
        CatalogStatusChips(selected: _filter, onChange: (filter) => setState(() => _filter = filter)),
        const SizedBox(height: 10),
        Text('${matches.length} ${matches.length == 1 ? 'match' : 'matches'}',
          style: TextStyle(color: colors.textMuted, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        if (matches.isEmpty && !state.isLoading)
          EmptyPanel(icon: Icons.event_busy_outlined, title: 'No available matches',
            message: _showUndated ? 'No undated matches match this filter.' :
              'There are no matching fixtures or results for this date in your feed.',
            action: _filter != MatchFilter.all ? 'Clear filter' : null,
            onAction: () => setState(() => _filter = MatchFilter.all)),
        ...matches.map((m) => linkedMatchCard(context, m)),
      ]),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.month, required this.selected, required this.today,
    required this.byDay, required this.onSelect});
  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final Map<DateTime, List<MatchModel>> byDay;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final leading = DateTime(month.year, month.month).weekday - 1;
    final total = DateTime(month.year, month.month + 1, 0).day;
    final rows = ((leading + total) / 7).ceil();
    return Column(children: [
      for (int week = 0; week < rows; week++)
        Row(children: [
          for (int weekday = 0; weekday < 7; weekday++)
            Expanded(child: _cell(context, week * 7 + weekday - leading + 1, total)),
        ]),
    ]);
  }

  Widget _cell(BuildContext context, int day, int total) {
    if (day < 1 || day > total) return const SizedBox(height: 48);
    final date = DateTime(month.year, month.month, day);
    final matches = byDay[date] ?? const <MatchModel>[];
    final active = date == selected;
    final isToday = date == today;
    final colors = AppColors.of(context);
    final label = DateFormat('yyyy-MM-dd').format(date);
    final hasLive = matches.any((m) => m.isLive);
    final dotColor = hasLive ? colors.liveRed : active ? colors.onPrimary :
      matches.isNotEmpty && matches.every((m) => m.isStale) ? colors.upcomingAmber : colors.primary;
    return Padding(padding: const EdgeInsets.all(1),
      child: Semantics(
        selected: active, button: true,
        label: '${DateFormat('d MMMM yyyy').format(date)}, ${matches.length} matches',
        child: InkWell(
          key: ValueKey('calendar-day-$label'),
          borderRadius: BorderRadius.circular(10),
          onTap: () => onSelect(date),
          child: Container(height: 46,
            decoration: BoxDecoration(
              color: active ? colors.primary : isToday ? colors.primary.withValues(alpha: .09) : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: isToday && !active ? Border.all(color: colors.primary.withValues(alpha: .55)) : null,
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('$day', style: TextStyle(fontWeight: active || isToday ? FontWeight.w800 : FontWeight.w500,
                color: active ? colors.onPrimary : colors.textPrimary)),
              const SizedBox(height: 3),
              if (matches.isEmpty) const SizedBox(height: 12)
              else Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                Container(width: 5, height: 5, decoration: BoxDecoration(
                  color: dotColor, shape: BoxShape.circle)),
                const SizedBox(width: 3),
                Flexible(child: Text('${matches.length}',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
                    color: active ? colors.onPrimary : colors.textMuted))),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}
