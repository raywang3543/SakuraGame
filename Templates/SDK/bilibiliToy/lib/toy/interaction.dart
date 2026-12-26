import 'dart:async';

import 'interaction_stub.dart'
    if (dart.library.js_interop) 'interaction_web.dart';

part 'interaction_unlock.dart';

class ToyInteractionException implements Exception {
  const ToyInteractionException(this.type, {this.code, this.message});

  final String type;
  final int? code;
  final String? message;

  @override
  String toString() => 'ToyInteractionException($type, $code, $message)';
}

typedef ToyAuthorRelation = ({String status, ToyAuthorRelationData? data});

typedef ToyAuthorRelationData = ({
  bool isFollowing,
  bool isAuthor,
  bool isOldFan,
  bool hasFanMedal,
  String? fanMedalName,
  int? fanMedalLevel,
  bool? isFanMedalActive,
  bool isCharging,
  int? followTime,
});

/// Exactly one identifier per video. Preserve the case of BV IDs.
final class ToyVideoRef {
  const ToyVideoRef.aid(int id) : aid = id, bvid = null;
  const ToyVideoRef.bvid(String id) : aid = null, bvid = id;

  final int? aid;
  final String? bvid;

  Map<String, Object> _params() {
    if (aid != null) return {'aid': _checkAid(aid!)};
    if (!_validBvid.hasMatch(bvid!)) throw ArgumentError.value(bvid, 'bvid');
    return {'bvid': bvid!};
  }
}

typedef ToyVideoAction = ({
  int aid,
  String bvid,
  ToyVideoRef? ref,
  String status,
  bool? liked,
  int? coinCount,
  bool? favorited,
});

typedef ToyVideoUserActions = ({String status, List<ToyVideoAction> items});

const _invalid = ToyInteractionException('invalid_response');
const _maxAid = 9007199254740991;
// Same BV alphabet and length as toy-sdk.js.
final _validBvid = RegExp(
  r'^BV1[FcwAPNKTMug3GV5Lj7EJnHpWsx4tb8haYeviqBz6rkCy12mUSDQX9RdoZf]{9}$',
);
int _checkAid(int aid) =>
    RangeError.checkValueInInterval(aid, 1, _maxAid, 'aid');

/// Read-only checks and user-initiated navigation. No startup calls.
abstract final class ToyInteraction {
  /// Call directly from a tap. Opening a space does not prove a follow.
  static Future<void> openSpace({required String mid}) async {
    if (!RegExp(r'^[1-9]\d{0,19}$').hasMatch(mid)) {
      throw ArgumentError.value(mid, 'mid');
    }
    await _request('navigate', {'type': 'space', 'id': mid});
  }

  /// Use the same case-sensitive BV ID for navigation and verification.
  static Future<void> openVideo({required String bvid}) async {
    if (!_validBvid.hasMatch(bvid)) throw ArgumentError.value(bvid, 'bvid');
    await _request('navigate', {'type': 'video', 'id': bvid});
  }

  static Future<ToyAuthorRelation> getAuthorRelation() async {
    final result = await _call('getAuthorRelation', const {});
    final status = result['status'] as String;
    if (status != 'ok') return (status: status, data: null);
    final data = result['data'];
    if (data case {
      'isFollowing': bool following,
      'isAuthor': bool author,
      'isOldFan': bool oldFan,
      'hasFanMedal': bool medal,
      'isCharging': bool charging,
    }) {
      return (
        status: status,
        data: (
          isFollowing: following,
          isAuthor: author,
          isOldFan: oldFan,
          hasFanMedal: medal,
          fanMedalName: _optional<String>(data['fanMedalName']),
          fanMedalLevel: _optional<int>(data['fanMedalLevel']),
          isFanMedalActive: _optional<bool>(data['isFanMedalActive']),
          isCharging: charging,
          followTime: _optional<int>(data['followTime']),
        ),
      );
    }
    throw _invalid;
  }

  /// Supply one list of 1–50 entries. The SDK may merge aliases for a video.
  /// Match by ID, and check each item's status even for a partial result.
  static Future<ToyVideoUserActions> getVideoUserActions({
    List<int>? aids,
    List<ToyVideoRef>? videos,
  }) async {
    if ((aids == null) == (videos == null)) {
      throw ArgumentError('Provide exactly one of aids or videos');
    }
    final count = aids?.length ?? videos!.length;
    RangeError.checkValueInInterval(count, 1, 50, 'length');
    final result = await _call('getVideoUserActions', {
      if (aids != null) 'aids': aids.map(_checkAid).toList(),
      if (videos != null)
        'videos': [for (final video in videos) video._params()],
    });
    final status = result['status'] as String;
    if (status != 'ok' && status != 'partial') {
      return (status: status, items: const <ToyVideoAction>[]);
    }
    final items = result['items'];
    if (items is! List || items.isEmpty || items.length > count) throw _invalid;
    final actions = List<ToyVideoAction>.unmodifiable(items.map(_item));
    for (final item in actions) {
      if (item.status != 'ok') continue;
      final requested =
          aids?.contains(item.aid) ??
          videos!.any((v) => v.aid == item.aid || v.bvid == item.bvid);
      if (!requested) throw _invalid;
    }
    return (status: status, items: actions);
  }

  static ToyVideoAction _item(Object? item) {
    if (item case {
      'aid': int aid,
      'bvid': String bvid,
      'status': String status,
    }) {
      final ref = switch (item['ref']) {
        null => null,
        {'aid': int id} when id == aid => ToyVideoRef.aid(id),
        {'bvid': String id} when id == bvid => ToyVideoRef.bvid(id),
        _ => throw _invalid,
      };
      final ok = status == 'ok';
      if (ok &&
          (aid <= 0 ||
              aid > _maxAid ||
              !_validBvid.hasMatch(bvid) ||
              item['liked'] is! bool ||
              item['favorited'] is! bool ||
              item['coinCount'] is! int ||
              (item['coinCount'] as int) < 0)) {
        throw _invalid;
      }
      return (
        aid: aid,
        bvid: bvid,
        ref: ref,
        status: status,
        liked: ok ? item['liked'] as bool : null,
        coinCount: ok ? item['coinCount'] as int : null,
        favorited: ok ? item['favorited'] as bool : null,
      );
    }
    throw _invalid;
  }

  static T? _optional<T>(Object? value) {
    if (value is T?) return value;
    throw _invalid;
  }

  static Future<Map<Object?, Object?>> _call(
    String method,
    Map<String, Object> params,
  ) async {
    final data = await _request(method, params);
    if (data is! Map<Object?, Object?> || data['status'] is! String) {
      throw _invalid;
    }
    return data;
  }

  static Future<Object?> _request(
    String method,
    Map<String, Object> params,
  ) async {
    const unavailable = ToyInteractionException('unavailable');
    if (!const bool.fromEnvironment('BILIBILI_TOY')) throw unavailable;
    final result = await callToyInteraction(method, params);
    if (result == null) throw unavailable;
    if (result['error'] case String type) {
      throw ToyInteractionException(
        type,
        code: _optional<int>(result['code']),
        message: _optional<String>(result['message']),
      );
    }
    return result['data'];
  }
}
