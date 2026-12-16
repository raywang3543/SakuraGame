import 'rank_stub.dart' if (dart.library.js_interop) 'rank_web.dart';

enum ToyRankPeriod { all, month, week, day }

typedef ToyRankItem = ({int rank, int score, String nickname, String avatar});
typedef ToyMyRank = ({bool ranked, int rank, int score});

/// Older hosts can return the list without the participant count.
typedef ToyRankInfo = ({List<ToyRankItem> list, int? total});

class ToyRankException implements Exception {
  const ToyRankException(this.type, {this.code, this.message});

  final String type;
  final int? code;
  final String? message;

  @override
  String toString() => 'ToyRankException($type, $code, $message)';
}

/// Toy scores belong to one of five independent boards. Reads default to
/// the all-time board. No requests are made until a method is called.
abstract final class ToyLeaderboard {
  /// Submit once at settlement. Returns the all-time best, including this run.
  static Future<int> submitScore({required int score, int board = 1}) async {
    RangeError.checkValueInInterval(score, -16777216, 16777215, 'score');
    final data = await _call('submitScore', {
      'board': _board(board),
      'score': score,
    });
    if (data case {'score': int best}) return best;
    throw _invalidResponse;
  }

  /// Guests may read the list. Keep the server's ordering and tie-breaks.
  static Future<List<ToyRankItem>> getRankList({
    int board = 1,
    ToyRankPeriod period = ToyRankPeriod.all,
    int? limit,
  }) async {
    return _items(await _call('getRankList', _query(board, period, limit)));
  }

  /// Only fall back on unsupported hosts. Never infer total from a top-N list.
  static Future<ToyRankInfo> getRankInfo({
    int board = 1,
    ToyRankPeriod period = ToyRankPeriod.all,
    int? limit,
  }) async {
    final params = _query(board, period, limit);
    try {
      final data = await _call('getRankInfo', params);
      if (data case {'total': int total, 'list': final list}) {
        return (list: _items(list), total: total);
      }
      throw _invalidResponse;
    } on ToyRankException catch (error) {
      if (error.type != 'unsupported') rethrow;
      return (list: _items(await _call('getRankList', params)), total: null);
    }
  }

  /// Use ranked to distinguish an unranked player from a score of zero.
  static Future<ToyMyRank> getMyRank({
    int board = 1,
    ToyRankPeriod period = ToyRankPeriod.all,
  }) async {
    final data = await _call('getMyRank', _query(board, period, null));
    if (data case {
      'ranked': bool ranked,
      'rank': int rank,
      'score': int score,
    }) {
      return (ranked: ranked, rank: rank, score: score);
    }
    throw _invalidResponse;
  }

  /// Clears this player's scores for all periods on the selected boards.
  /// Require an explicit selection: the SDK treats an empty array as board 1.
  static Future<void> clearScore({required List<int> boards}) async {
    if (boards.isEmpty) throw ArgumentError.value(boards, 'boards');
    await _call('clearScore', {'boards': boards.map(_board).toSet().toList()});
  }

  static int _board(int value) =>
      RangeError.checkValueInInterval(value, 1, 5, 'board');

  static Map<String, Object> _query(
    int board,
    ToyRankPeriod period,
    int? limit,
  ) => {
    'board': _board(board),
    'period': period.name,
    if (limit != null)
      'limit': RangeError.checkValueInInterval(limit, 1, 100, 'limit'),
  };

  static const _invalidResponse = ToyRankException('invalid_response');

  static List<ToyRankItem> _items(Object? data) {
    if (data is! List) throw _invalidResponse;
    return List<ToyRankItem>.unmodifiable(
      data.map((item) {
        if (item case {
          'rank': int rank,
          'score': int score,
          'nickname': String nickname,
          'avatar': String avatar,
        }) {
          return (rank: rank, score: score, nickname: nickname, avatar: avatar);
        }
        throw _invalidResponse;
      }),
    );
  }

  static Future<Object?> _call(
    String method,
    Map<String, Object> params,
  ) async {
    const unavailable = ToyRankException('unavailable');
    if (!const bool.fromEnvironment('BILIBILI_TOY')) throw unavailable;
    final result = await callToyRank(method, params);
    if (result == null) throw unavailable;
    if (result['error'] case String type) {
      throw ToyRankException(
        type,
        code: result['code'] as int?,
        message: result['message'] as String?,
      );
    }
    return result['data'];
  }
}
