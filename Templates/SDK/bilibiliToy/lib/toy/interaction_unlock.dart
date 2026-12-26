part of 'interaction.dart';

/// One optional reward for one player. Keep this instance across rebuilds.
/// Persist the reward in the game and restore it via [initiallyUnlocked].
final class ToyInteractionUnlock {
  ToyInteractionUnlock({
    required this.onUnlock,
    this.onChanged,
    this.requireFollow = true,
    this.likeBvid,
    bool initiallyUnlocked = false,
  }) : _unlocked = initiallyUnlocked {
    if (!requireFollow && likeBvid == null) {
      throw ArgumentError('Select a follow or video like condition');
    }
    if (likeBvid != null && !_validBvid.hasMatch(likeBvid!)) {
      throw ArgumentError.value(likeBvid, 'likeBvid');
    }
  }

  final bool requireFollow;
  final String? likeBvid;
  final void Function() onUnlock;
  final void Function()? onChanged;

  bool _disposed = false;
  bool _busy = false;
  bool _unlocked;
  bool? _following, _liked;
  ToyInteractionException? _error;
  void Function()? _stop;

  bool get busy => _busy;
  bool get unlocked => _unlocked;
  bool? get following => _following;
  bool? get liked => _liked;
  ToyInteractionException? get error => _error;

  bool get _blocked => _disposed || _busy || _unlocked;

  /// Pass the current Toy creator's UID. Only their follow status is queryable.
  Future<void> openSpace({required String mid}) {
    if (!requireFollow) throw StateError('No follow condition');
    return _open(() => ToyInteraction.openSpace(mid: mid));
  }

  Future<void> openVideo() {
    final id = likeBvid;
    if (id == null) throw StateError('No video condition');
    return _open(() => ToyInteraction.openVideo(bvid: id));
  }

  void _cancelReturn() {
    _stop?.call();
    _stop = null;
  }

  Future<void> _open(Future<void> Function() navigate) async {
    if (_blocked) return;
    _cancelReturn();
    _busy = true;
    _error = null;
    // A fast return can precede the navigate acknowledgement. In that case
    // wait for success before checking. Never await anything before the tap.
    var returned = false;
    if (const bool.fromEnvironment('BILIBILI_TOY')) {
      _stop = watchToyReturn(() {
        returned = true;
        if (!_busy) unawaited(check());
      });
    }
    try {
      final opening = navigate();
      onChanged?.call();
      await opening;
    } on ToyInteractionException catch (e) {
      _error = e;
    } on ArgumentError {
      _error = const ToyInteractionException('invalid_param');
    } finally {
      _busy = false;
      if (_error != null) _cancelReturn();
    }
    if (_disposed) return;
    if (returned && _error == null) {
      await check();
    } else {
      onChanged?.call();
    }
  }

  /// Check on demand or once after a return. Never combine stale answers.
  Future<void> check() async {
    if (_blocked) return;
    _cancelReturn();
    _busy = true;
    _following = _liked = null;
    _error = null;
    onChanged?.call();
    try {
      if (requireFollow) {
        final result = await ToyInteraction.getAuthorRelation();
        if (_disposed) return;
        if (result.status != 'ok') throw ToyInteractionException(result.status);
        _following = result.data?.isFollowing;
      }
      final id = likeBvid;
      if (id != null) {
        final result = await ToyInteraction.getVideoUserActions(
          videos: [ToyVideoRef.bvid(id)],
        );
        if (_disposed) return;
        if (result.status != 'ok') throw ToyInteractionException(result.status);
        final item = result.items.where((v) => v.bvid == id).singleOrNull;
        if (item == null) throw _invalid;
        if (item.status != 'ok') throw ToyInteractionException(item.status);
        _liked = item.liked;
      }
      _unlocked =
          (!requireFollow || _following == true) &&
          (likeBvid == null || _liked == true);
    } on ToyInteractionException catch (e) {
      _error = e;
    } finally {
      _busy = false;
    }
    if (_disposed) return;
    if (_unlocked) onUnlock();
    if (!_disposed) onChanged?.call();
  }

  /// Detach any pending return and ignore outstanding platform responses.
  void dispose() {
    _disposed = true;
    _cancelReturn();
  }
}
