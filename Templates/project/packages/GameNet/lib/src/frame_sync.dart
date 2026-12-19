import 'dart:math' as math;

import 'protocol.dart';
import 'simulation.dart';

typedef FrameResult = ({int? recoveryTick, List<String> committedEvents});

/// Per-connection limit. The negotiated window remains the host's hard cap.
final class FrameWindow {
  FrameWindow(this._settings) {
    reset();
  }

  final TickSettings _settings;
  late int _size;
  double? _lastRtt;
  double _jitter = 0;
  int _lastAck = 0, _lowerSamples = 0;

  int get size => _size;

  void reset() {
    _size = math.min(_settings.inputLead + 2, _settings.predictionWindow);
    _lastRtt = null;
    _jitter = 0;
    _lastAck = _lowerSamples = 0;
  }

  void observe({
    required double rttTicks,
    required int lead,
    required int ack,
    required int occupied,
  }) {
    final previous = _lastRtt;
    _lastRtt = rttTicks;
    if (previous != null) {
      _jitter += ((rttTicks - previous).abs() - _jitter) / 4;
    }
    // Allow for a delayed confirmation and bursts between heartbeats.
    final slack = math.max(2, (rttTicks / 2 + 2 * _jitter).ceil());
    final desired = math.min(lead + slack, _settings.predictionWindow);
    final progressing = ack > _lastAck;
    _lastAck = ack;
    if (desired >= _size || !progressing) {
      _lowerSamples = 0;
      _size = math.max(_size, desired);
      return;
    }

    // A single good sample must not retract a target already sent or
    // invalidate speculative history. Wait for sustained spare capacity.
    if (++_lowerSamples >= 3 && occupied < _size) _size--;
  }

  void missedInput(int lead) {
    _lowerSamples = 0;
    _size = math.min(_settings.predictionWindow, math.max(_size + 1, lead + 2));
  }
}

final class FrameSync<S> {
  FrameSync(this.simulation, this.codec, RoomSpec spec, this.slot, this.localAt)
    : window = FrameWindow(spec.ticks);

  final NetSimulation<S> simulation;
  final SnapshotCodec<S> codec;
  final FrameWindow window;
  final int slot;
  final NetInput? Function(int tick) localAt;
  final _history = <int, _Frame<S>>{};
  late _Frame<S> _confirmed;
  int confirmedTick = 0, predictedTick = 0;
  int rollbackCount = 0;
  int? lastRollbackTick, lastDesyncTick;
  bool recovering = false;

  S get state => _history[predictedTick]?.state ?? _confirmed.state;
  String get digest => _confirmed.digest;

  void restore(int tick, S state, String digest, List<NetInput> sustained) {
    simulation.restore(state);
    _history.clear();
    _confirmed = _Frame(state, List.unmodifiable(sustained), digest, const []);
    confirmedTick = predictedTick = tick;
    recovering = false;
  }

  void clearLocal() {
    _history.clear();
    predictedTick = confirmedTick;
    simulation.restore(_confirmed.state);
  }

  void predict(int target) {
    if (recovering) return;
    // Also bounds the number of steps re-simulated on a rollback.
    target = math.min(target, confirmedTick + window.size);
    while (predictedTick < target) {
      final previous = _history[predictedTick] ?? _confirmed;
      final tick = ++predictedTick;
      final inputs = [for (final input in previous.inputs) input.sustained()];
      inputs[slot] = localAt(tick) ?? inputs[slot];
      _history[tick] = _step(tick, inputs);
    }
  }

  FrameResult confirm(int tick, List<NetInput> inputs, String expectedDigest) {
    if (recovering || tick <= confirmedTick) {
      return (recoveryTick: null, committedEvents: const []);
    }
    if (tick != confirmedTick + 1) return _desync(confirmedTick + 1);

    final previousPrediction = predictedTick;
    final predicted = _history[tick];
    late _Frame<S> next;
    if (predicted != null && _sameInputs(predicted.inputs, inputs)) {
      next = predicted;
    } else {
      if (tick <= predictedTick) {
        rollbackCount++;
        lastRollbackTick = tick;
      }
      simulation.restore(_confirmed.state);
      _history.clear();
      predictedTick = tick;
      next = _step(tick, inputs);
    }
    if (next.digest != expectedDigest) return _desync(tick);

    _confirmed = next;
    confirmedTick = tick;
    _history.remove(tick);
    predict(previousPrediction);
    return (recoveryTick: null, committedEvents: next.events);
  }

  FrameResult _desync(int tick) {
    lastDesyncTick = tick;
    recovering = true;
    clearLocal();
    return (recoveryTick: tick, committedEvents: const []);
  }

  _Frame<S> _step(int tick, List<NetInput> inputs) {
    final immutable = List<NetInput>.unmodifiable(inputs);
    simulation.step(tick, immutable);
    final state = simulation.save();
    final source = simulation;
    return _Frame(
      state,
      immutable,
      codec.digest(state),
      readStepEvents(source),
    );
  }

  bool _sameInputs(List<NetInput> a, List<NetInput> b) =>
      a.length == b.length &&
      Iterable<int>.generate(a.length).every((i) => a[i] == b[i]);
}

List<String> readStepEvents(Object? simulation) => simulation is NetEventSource
    ? List.unmodifiable(simulation.stepEventIds)
    : const [];

final class _Frame<S> {
  _Frame(this.state, this.inputs, this.digest, this.events);
  final S state;
  final List<NetInput> inputs;
  final String digest;
  final List<String> events;
}
