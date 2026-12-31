import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/match_model.dart';
import 'match_repository.dart';

/// Reads normalized matches from a private-key-holding server, never CricAPI
/// directly. Only the proxy's base URL is included in the Flutter build.
class CricketHttpRepository implements MatchRepository {
  CricketHttpRepository({
    required this.baseUrl,
    required http.Client client,
    this.pollInterval = const Duration(minutes: 20),
  }) : _client = client;

  final String baseUrl;
  final http.Client _client;
  final Duration pollInterval;

  Uri get _matchesUri {
    final base = Uri.tryParse(baseUrl.trim());
    if (base == null ||
        !['http', 'https'].contains(base.scheme) ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment) {
      throw const FormatException('Invalid cricket proxy URL.');
    }

    final path = base.path.replaceFirst(RegExp(r'/$'), '');
    return base.replace(path: '$path/matches');
  }

  @override
  Future<List<MatchModel>> getMatches() async {
    final uri = _matchesUri;
    final http.Response response;
    try {
      response = await _client.get(
        uri,
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 20));
    } catch (_) {
      throw Exception('Cannot reach the cricket data server. Is the proxy running?');
    }

    if (response.statusCode != 200) {
      String? errorCode;
      try {
        final body = jsonDecode(response.body);
        final code = body is Map<String, dynamic> ? body['code'] : null;
        if (code is String && RegExp(r'^[A-Z_0-9]{1,64}
    }

    try {
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic> || json['data'] is! List) {
        throw const FormatException();
      }
      final raw = json['data'] as List;
      return raw.map((entry) {
        if (entry is! Map<String, dynamic> ||
            entry['matchId'] is! String ||
            (entry['matchId'] as String).isEmpty) {
          throw const FormatException();
        }
        return MatchModel.fromJson(entry);
      }).toList();
    } catch (_) {
      throw const FormatException('The cricket server returned invalid match data.');
    }
  }

  @override
  Stream<List<MatchModel>> watchMatches() async* {
    try {
      yield await getMatches();
    } catch (error, stackTrace) {
      yield* Stream<List<MatchModel>>.error(error, stackTrace);
    }

    // Stream.periodic is cancelled when Riverpod disposes the subscription.
    // Manual refreshes use the same server cache and do not spend another
    // upstream request inside the cache window.
    yield* Stream<int>.periodic(pollInterval, (index) => index)
        .asyncMap((_) => getMatches());
  }

  @override
  Future<MatchModel?> getMatchById(String matchId) async {
    final matches = await getMatches();
    for (final match in matches) {
      if (match.matchId == matchId) return match;
    }
    return null;
  }
}
).hasMatch(code)) {
          errorCode = code;
        }
      } catch (_) {
        // Never display the raw proxy body.
      }
      throw Exception('Cricket data server returned HTTP ${response.statusCode}${errorCode != null ? ' ($errorCode)' : ''}.');
    }

    try {
      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic> || json['data'] is! List) {
        throw const FormatException();
      }
      final raw = json['data'] as List;
      return raw.map((entry) {
        if (entry is! Map<String, dynamic> ||
            entry['matchId'] is! String ||
            (entry['matchId'] as String).isEmpty) {
          throw const FormatException();
        }
        return MatchModel.fromJson(entry);
      }).toList();
    } catch (_) {
      throw const FormatException('The cricket server returned invalid match data.');
    }
  }

  @override
  Stream<List<MatchModel>> watchMatches() async* {
    try {
      yield await getMatches();
    } catch (error, stackTrace) {
      yield* Stream<List<MatchModel>>.error(error, stackTrace);
    }

    // Stream.periodic is cancelled when Riverpod disposes the subscription.
    // Manual refreshes use the same server cache and do not spend another
    // upstream request inside the cache window.
    yield* Stream<int>.periodic(pollInterval, (index) => index)
        .asyncMap((_) => getMatches());
  }

  @override
  Future<MatchModel?> getMatchById(String matchId) async {
    final matches = await getMatches();
    for (final match in matches) {
      if (match.matchId == matchId) return match;
    }
    return null;
  }
}
