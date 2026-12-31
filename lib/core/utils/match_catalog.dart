
import '../../models/match_model.dart';
import '../../models/team_model.dart';

const maxArchivedMatches = 300;

String teamKey(String name) => name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

bool involvesTeam(MatchModel match, String key) =>
    teamKey(match.team1.name) == key || teamKey(match.team2.name) == key;

/// Latest known match date first; unknown dates come last.
List<MatchModel> newestMatches(Iterable<MatchModel> matches) {
  final sorted = matches.toList();
  sorted.sort((a, b) {
    final x = a.matchDate;
    final y = b.matchDate;
    if (x == null && y != null) return 1;
    if (x != null && y == null) return -1;
    final order = y?.compareTo(x!) ?? 0;
    return order != 0 ? order : a.matchId.compareTo(b.matchId);
  });
  return sorted;
}

/// Keep only completed matches, indexed by the provider's match ID.
List<MatchModel> mergeCompletedMatches(
  Iterable<MatchModel> archived,
  Iterable<MatchModel> current, {
  int limit = maxArchivedMatches,
}) {
  final entries = <String, MatchModel>{
    for (final match in archived)
      if (match.isCompleted && match.matchId.isNotEmpty) match.matchId: match,
  };
  for (final match in current) {
    if (match.matchId.isEmpty) continue;
    final previous = entries[match.matchId];
    if (previous?.updatedAt != null && match.updatedAt != null &&
        match.updatedAt!.isBefore(previous!.updatedAt!)) continue;
    if (match.isStale && previous?.isCompleted == true) continue;
    if (match.isCompleted) {
      // Preserve known tournament metadata if the current feed loses it.
      entries[match.matchId] = previous != null && !hasSeriesName(match.seriesName) &&
          hasSeriesName(previous.seriesName) && seriesKey(previous) == seriesKey(match)
        ? match.copyWith(seriesName: previous.seriesName)
        : match;
    } else {
      entries.remove(match.matchId);
    }
  }
  return List.unmodifiable(newestMatches(entries.values).take(limit));
}

/// Current fixtures/scores take precedence over the local history.
List<MatchModel> combineCatalog(
  Iterable<MatchModel> archive, Iterable<MatchModel> current,
) {
  final entries = <String, MatchModel>{
    for (final match in archive)
      if (match.matchId.isNotEmpty) match.matchId: match,
  };
  for (final match in current) {
    if (match.matchId.isEmpty) continue;
    final previous = entries[match.matchId];
    if (match.isStale && previous?.isCompleted == true) continue;
    entries[match.matchId] = previous != null && !hasSeriesName(match.seriesName) &&
        hasSeriesName(previous.seriesName) && seriesKey(previous) == seriesKey(match)
      ? match.copyWith(seriesName: previous.seriesName) : match;
  }
  return List.unmodifiable(entries.values);
}

bool hasSeriesName(String name) {
  final value = name.trim().toLowerCase();
  return value.isNotEmpty && !['current matches', 'unknown series', 'unknown', 'n/a'].contains(value);
}

bool hasSeriesId(String id) =>
  id.trim().isNotEmpty && !['current-matches', 'unknown', 'n/a'].contains(id.trim().toLowerCase());

/// Group by provider identity, not the shared "Current matches" placeholder.
String seriesKey(MatchModel match) {
  if (hasSeriesId(match.seriesId)) return 'id:${match.seriesId.trim()}';
  if (hasSeriesName(match.seriesName)) return 'name:${teamKey(match.seriesName)}';
  return 'unclassified';
}

class TeamGroup {
  const TeamGroup(this.key, this.team, this.matches);
  final String key;
  final TeamModel team;
  final List<MatchModel> matches;
}

List<TeamGroup> groupTeams(Iterable<MatchModel> matches) {
  final teams = <String, TeamModel>{};
  final grouped = <String, List<MatchModel>>{};
  for (final match in matches) {
    final seen = <String>{};
    for (final team in [match.team1, match.team2]) {
      final key = teamKey(team.name);
      if (key.isEmpty || key == 'unknown team' || !seen.add(key)) continue;
      teams[key] = team;
      (grouped[key] ??= []).add(match);
    }
  }
  final groups = [
    for (final entry in grouped.entries)
      TeamGroup(entry.key, teams[entry.key]!, newestMatches(entry.value)),
  ];
  groups.sort((a, b) => a.key.compareTo(b.key));
  return groups;
}

class SeriesGroup {
  SeriesGroup(this.key, Iterable<MatchModel> matches) : matches = newestMatches(matches);
  final String key;
  final List<MatchModel> matches;

  List<TeamGroup> get teams => groupTeams(matches);
  bool get isUnclassified => key == 'unclassified';
  String? get providerName => matches
      .map((m) => m.seriesName.trim()).where(hasSeriesName).firstOrNull;
  String? get providerId => key.startsWith('id:') ? key.substring(3) : null;
  String get shortId {
    final id = providerId ?? '';
    return id.length > 8 ? id.substring(0, 8) : id;
  }
  String get title {
    if (isUnclassified) return 'Unclassified matches';
    if (providerName != null) return providerName!;
    final participants = teams;
    if (participants.length == 2) {
      return '${participants[0].team.name} vs ${participants[1].team.name}';
    }
    return 'Unnamed series';
  }
  String get description => isUnclassified
      ? 'Series identity not provided'
      : providerName == null
        ? 'Series name unavailable${shortId.isEmpty ? '' : ' · ID $shortId'}'
        : '${teams.length} teams';
}

List<SeriesGroup> groupSeries(Iterable<MatchModel> matches) {
  final grouped = <String, List<MatchModel>>{};
  for (final match in matches) {
    (grouped[seriesKey(match)] ??= []).add(match);
  }
  final groups = [
    for (final entry in grouped.entries) SeriesGroup(entry.key, entry.value),
  ];
  groups.sort((a, b) {
    if (a.isUnclassified != b.isUnclassified) return a.isUnclassified ? 1 : -1;
    final titleOrder = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    return titleOrder != 0 ? titleOrder : a.key.compareTo(b.key);
  });
  return groups;
}

/// Calendar uses the same local timezone as the score/date displays.
DateTime localDay(DateTime value) {
  final date = value.toLocal();
  return DateTime(date.year, date.month, date.day);
}

Map<DateTime, List<MatchModel>> matchesByDay(Iterable<MatchModel> matches) {
  final days = <DateTime, List<MatchModel>>{};
  for (final match in matches) {
    final date = match.matchDate;
    if (date != null) (days[localDay(date)] ??= []).add(match);
  }
  for (final entry in days.entries) {
    entry.value.sort((a, b) => a.matchDate!.compareTo(b.matchDate!));
  }
  return days;
}

/// Prefer today; otherwise open on the nearest day with a known match.
DateTime initialCalendarDay(Iterable<MatchModel> matches, DateTime now) {
  final today = localDay(now);
  final dates = matchesByDay(matches).keys.toList();
  if (dates.isEmpty || dates.contains(today)) return today;
  dates.sort((a, b) {
    final distance = a.difference(today).inSeconds.abs()
        .compareTo(b.difference(today).inSeconds.abs());
    return distance == 0 ? a.compareTo(b) : distance;
  });
  return dates.first;
}
