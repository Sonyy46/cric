import '../../models/match_model.dart';
import '../../providers/match_provider.dart';

enum MatchSort { recommended, newest, earliest }

class MatchBrowserFilter {
  final MatchFilter status;
  final String? format;
  final MatchSort sort;

  const MatchBrowserFilter({
    this.status = MatchFilter.all,
    this.format,
    this.sort = MatchSort.recommended,
  });

  List<MatchModel> apply(Iterable<MatchModel> matches, {String query = ''}) {
    final search = query.trim().toLowerCase();
    final result = matches.where((m) {
      if (status != MatchFilter.all && m.status.name != status.name) return false;
      if (format != null && m.matchType?.trim().toUpperCase() != format) return false;
      final fields = [m.team1.name, m.team1.shortName, m.team2.name,
        m.team2.shortName, m.seriesName, m.venue ?? '', m.matchType ?? ''];
      return search.isEmpty || fields.any((value) => value.toLowerCase().contains(search));
    }).toList();
    if (sort != MatchSort.recommended) {
      result.sort((a, b) {
        final x = a.matchDate;
        final y = b.matchDate;
        if (x == null) return y == null ? 0 : 1;
        if (y == null) return -1;
        return sort == MatchSort.newest ? y.compareTo(x) : x.compareTo(y);
      });
    }
    return result;
  }
}

List<String> availableFormats(Iterable<MatchModel> matches) {
  return (matches.map((m) => m.matchType?.trim().toUpperCase())
      .whereType<String>().where((value) => value.isNotEmpty).toSet().toList())..sort();
}

DateTime? newestMatchUpdate(Iterable<MatchModel> matches) {
  DateTime? newest;
  for (final match in matches) {
    final update = match.updatedAt;
    if (update != null && (newest == null || update.isAfter(newest))) newest = update;
  }
  return newest;
}
