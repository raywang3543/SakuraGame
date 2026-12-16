import 'charge_stub.dart' if (dart.library.js_interop) 'charge_web.dart';

class ToyChargeException implements Exception {
  const ToyChargeException(this.type, {this.code, this.message});

  final String type;
  final int? code;
  final String? message;

  @override
  String toString() => 'ToyChargeException($type, $code, $message)';
}

/// Only an explicit true grants access. Null means the tier is unknown.
class ToyChargeUnlock {
  const ToyChargeUnlock._(this.status, this.unlocked);

  final String status;
  final bool? unlocked;

  static ToyChargeUnlock _parse(Object? result) {
    if (result case {'status': 'ok', 'data': {'unlocked': bool value}}) {
      return ToyChargeUnlock._('ok', value);
    }
    if (result case {'status': String status} when status != 'ok') {
      return ToyChargeUnlock._(status, null);
    }
    return const ToyChargeUnlock._('invalid_response', null);
  }
}

/// Monthly support for the current Toy author. All prices are in fen.
abstract final class ToyCharge {
  static Future<ToyChargeUnlock> getChargeUnlock({
    required int minPrice,
  }) async {
    final data = await _call('getChargeUnlock', minPrice);
    return ToyChargeUnlock._parse(data);
  }

  /// Call directly from the player's tap. Completion only means the panel opened.
  static Future<void> openChargePanel({required int minPrice}) async {
    await _call('openChargePanel', minPrice);
  }

  /// Subscribe after querying. The SDK rechecks only the last queried tier.
  /// Dispose the returned subscription before switching tiers or leaving.
  /// A null return means the host requires a manual refresh.
  static void Function()? onChargeUnlockChange(
    void Function(ToyChargeUnlock) listener,
  ) {
    if (!const bool.fromEnvironment('BILIBILI_TOY')) return null;
    return watchToyCharge((result) => listener(ToyChargeUnlock._parse(result)));
  }

  static Future<Object?> _call(String method, int minPrice) async {
    RangeError.checkValueInInterval(minPrice, 1, 1000000, 'minPrice');
    const unavailable = ToyChargeException('unavailable');
    if (!const bool.fromEnvironment('BILIBILI_TOY')) throw unavailable;
    final result = await callToyCharge(method, minPrice);
    if (result == null) throw unavailable;
    if (result['error'] case String type) {
      throw ToyChargeException(
        type,
        code: result['code'] as int?,
        message: result['message'] as String?,
      );
    }
    return result['data'];
  }
}
