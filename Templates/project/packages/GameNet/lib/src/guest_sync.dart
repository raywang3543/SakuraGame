import 'dart:math' as math;

import 'frame_sync.dart';
import 'protocol.dart';
import 'simulation.dart';
import 'state_sync.dart';

/// Owns the guest timeline across transport changes. Restoring a checkpoint
/// resets prediction but preserves the input sequence of the reserved slot.
final class GuestSync<S> {
  GuestSync(this.spec, int slot, NetSimulation<S> simulation, this.codec)
    : _state = spec.mode == SyncMode.state
          ? StateSync(simulation, spec, slot)
          : null,
      _lead = spec.ticks.inputLead {
    _frame = spec.mode == SyncMode.frame
        ? FrameSync(simulation, codec, spec, slot, _localAt)
        : null;
  }

  final RoomSpec spec;
  final SnapshotCodec<S> codec;
  late final FrameSync<S>? _frame;
  final StateSync<S>? _state;
  // Insertion order is target order. Both modes use this single window.
  final _pending = <int, NetInputFrame>{};
  int _ack = 0, _lead, _adjustedThrough = 0;
  int? _neutralUntil = 0;
  bool _relaxLead = false;
  NetInputFrame? _lastInput;
  int? _checkpoint;

  int get tick => _frame?.predictedTick ?? _state!.predictedTick;
  int get confirmedTick => _frame?.confirmedTick ?? _state!.confirmedTick;
  int get confirmedSequence => _ack;
  int get activeInputLead => _lead;
  int get activePredictionWindow =>
      _frame?.window.size ?? spec.ticks.predictionWindow;
  String get digest => _frame?.digest ?? _state!.digest;
  NetInputFrame? get lastInput => _lastInput;
  int? get lastCheckpoint => _checkpoint;
  bool get recovering => _frame?.recovering ?? false;
  int get pendingInputs => _pending.length;
  int get replayedInputs => _state?.replayedInputs ?? 0;
  int get rollbackCount => _frame?.rollbackCount ?? 0;
  int? get lastRollbackTick => _frame?.lastRollbackTick;
  int? get lastDesyncTick => _frame?.lastDesyncTick;
  Duration? snapshotAge(int now) =>
      _state == null ? null : Duration(microseconds: now - _state.receivedAt);

  NetPresentation<S> sample(int now) {
    if (_state != null) return _state.sample(now);
    return NetPresentation.single(_frame!.state, confirmedTick);
  }

  NetInput? _localAt(int tick) => _neutralUntil == null || tick < _neutralUntil!
      ? NetInput.neutral
      : _pending[tick]?.input;

  void clearLocal() {
    _pending.clear();
    // An in-flight confirmation may still contain a pre-pause held input.
    _neutralUntil = null;
    _frame?.clearLocal();
    _state?.clearLocal();
  }

  // A confirmation travels down and the next input travels back up.
  // Reserve one extra tick for the guest's send phase.
  void observeRoundTrip(int? microseconds) {
    if (microseconds == null) return;
    final settings = spec.ticks;
    final rttTicks =
        microseconds * settings.rate / Duration.microsecondsPerSecond;
    final estimate = rttTicks.ceil() + 1;
    final desired = estimate.clamp(
      settings.inputLead,
      settings.predictionWindow,
    );
    _relaxLead = desired < _lead && _ack > _adjustedThrough;
    if (desired > _lead) {
      _lead = desired;
      _adjustedThrough = _lastInput?.sequence ?? 0;
    }
    _frame?.window.observe(
      rttTicks: rttTicks,
      lead: _lead,
      ack: _ack,
      occupied:
          math.max(tick, _pending.isEmpty ? 0 : _lastInput!.tick) -
          confirmedTick,
    );
  }

  NetInputFrame? schedule(InputAccumulator input) {
    if (recovering) return null;
    if (_relaxLead) {
      // Reduce by at most one tick per successful probe. If the old target
      // is still queued, wait one step without consuming the button edges.
      _relaxLead = false;
      _lead--;
      if (_pending.isNotEmpty && _lastInput!.tick >= confirmedTick + _lead) {
        return null;
      }
    }
    // A live checkpoint may precede targets already queued on the host.
    final target = math.max(
      confirmedTick + _lead,
      _pending.isEmpty ? 0 : _lastInput!.tick + 1,
    );
    // Strictly increasing targets also bound the number of pending inputs.
    if (target > confirmedTick + activePredictionWindow) return null;
    final frame = NetInputFrame(
      target,
      (_lastInput?.sequence ?? 0) + 1,
      input.take(),
    );
    _neutralUntil ??= target;
    _pending[target] = frame;
    _frame?.predict(target - _lead + 1);
    _state?.predict(frame);
    return _lastInput = frame;
  }

  void _confirmInputs(int tick, int ack) {
    // If the host passed a target without acknowledging its sequence, our
    // current lead was insufficient. Probe one tick further ahead. Do not
    // count the rest of the same in-flight batch as more failed probes.
    _pending.removeWhere((target, frame) {
      if (frame.sequence == ack) _state?.acknowledge(frame);
      if (target > tick && frame.sequence > ack) return false;
      if (frame.sequence > ack && frame.sequence > _adjustedThrough) {
        _relaxLead = false;
        _lead = math.min(_lead + 1, spec.ticks.predictionWindow);
        _frame?.window.missedInput(_lead);
        _adjustedThrough = _lastInput!.sequence;
      }
      return true;
    });
    _ack = ack;
  }

  /// Null denotes a stale frame or a gap that requires a checkpoint.
  List<String>? confirmFrame(JsonObject body) {
    final frame = _frame;
    if (frame == null) {
      throw const FormatException('Frame sent to a state room');
    }
    final tick = readInt(body['tick'], 'confirmed tick', min: 1);
    final ack = _readAck(body);
    if (tick <= confirmedTick || ack < _ack) return null;
    final result = frame.confirm(
      tick,
      _decodeInputs(body['inputs']),
      _readDigest(body),
    );
    if (result.recoveryTick != null || frame.confirmedTick != tick) return null;
    _confirmInputs(tick, ack);
    return result.committedEvents;
  }

  bool applySnapshot(JsonObject body, int now) {
    final state = _state;
    if (state == null) {
      throw const FormatException('Snapshot sent to a frame room');
    }
    final tick = readInt(body['tick'], 'snapshot tick', min: 1);
    final ack = _readAck(body);
    if (tick <= confirmedTick || ack < _ack) return false;
    final snapshot = _decodeSnapshot(body);
    _confirmInputs(tick, ack);
    state.apply(tick, snapshot.state, snapshot.digest, now, _pending.values);
    return true;
  }

  bool restore(JsonObject body, int now, {bool welcome = false}) {
    final tick = readInt(body['tick'], 'checkpoint tick');
    final ack = _readAck(body);
    if (tick < confirmedTick || ack < _ack) return false;
    final snapshot = _decodeSnapshot(body);
    final inputs = _frame == null ? null : _decodeInputs(body['inputs']);
    if (welcome) {
      // A new connection clears the host queue but retains sequence numbers.
      _pending.clear();
      _frame?.window.reset();
      _neutralUntil = 0;
      _lead = spec.ticks.inputLead;
      _relaxLead = false;
      _adjustedThrough = _lastInput?.sequence ?? 0;
    }
    _confirmInputs(tick, ack);
    _frame?.restore(tick, snapshot.state, snapshot.digest, inputs!);
    _state?.restore(tick, snapshot.state, snapshot.digest, now);
    _checkpoint = tick;
    return true;
  }

  int _readAck(JsonObject body) => readInt(
    body['ack'],
    'input acknowledgment',
    max: _lastInput?.sequence ?? 0,
  );
  String _readDigest(JsonObject body) =>
      readString(body['digest'], 'state digest');

  ({S state, String digest}) _decodeSnapshot(JsonObject body) {
    final digest = _readDigest(body);
    late S state;
    try {
      state = codec.decode(body['state']);
    } catch (_) {
      throw const FormatException('Invalid simulation snapshot');
    }
    if (codec.digest(state) != digest) {
      throw const FormatException('Snapshot digest mismatch');
    }
    return (state: state, digest: digest);
  }

  List<NetInput> _decodeInputs(Object? data) {
    if (data is! List || data.length != spec.maxPlayers) {
      throw const FormatException('Invalid confirmed input set');
    }
    return List.unmodifiable(
      data.map((input) => NetInput.fromJson(readObject(input))),
    );
  }
}
