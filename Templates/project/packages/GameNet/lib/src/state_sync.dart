import 'dart:collection';
import 'dart:math' as math;

import 'protocol.dart';
import 'simulation.dart';

final class StateSync<S> {
  StateSync(this.simulation, this.spec, this.slot);

  final NetSimulation<S> simulation;
  final RoomSpec spec;
  final int slot;
  NetInputFrame? _confirmedInput, _previous;
  final _snapshots = Queue<({int tick, S state})>();
  late S local;
  int confirmedTick = 0, predictedTick = 0;
  int receivedAt = 0, replayedInputs = 0;
  double _presentationTick = 0;
  String digest = '';

  void restore(int tick, S state, String digest, int now) {
    _snapshots.clear();
    _presentationTick = tick.toDouble();
    _confirmedInput = null;
    apply(tick, state, digest, now, const []);
  }

  void acknowledge(NetInputFrame frame) => _confirmedInput = frame;

  void clearLocal() {
    _confirmedInput = null;
    _resetPrediction();
  }

  void _resetPrediction() {
    replayedInputs = 0;
    _previous = _confirmedInput;
    final baseline = _snapshots.last;
    simulation.restore(baseline.state);
    local = baseline.state;
    predictedTick = baseline.tick;
  }

  void apply(
    int tick,
    S state,
    String digest,
    int now,
    Iterable<NetInputFrame> pending,
  ) {
    confirmedTick = tick;
    receivedAt = now;
    this.digest = digest;
    _snapshots.addLast((tick: tick, state: state));
    while (_snapshots.length > 1 &&
        _snapshots.first.tick < tick - spec.ticks.history) {
      _snapshots.removeFirst();
    }

    _resetPrediction();
    for (final frame in pending) {
      predict(frame);
      replayedInputs++;
    }
  }

  // Project to the actual target, including initial lead and any later gaps.
  // Only the target tick carries button edges, both live and during replay.
  void predict(NetInputFrame frame) {
    assert(frame.tick > predictedTick);
    if (predictedTick + 1 < frame.tick) {
      final held = _previous?.input.sustained() ?? NetInput.neutral;
      final expires = (_previous?.tick ?? 0) + spec.ticks.predictionWindow;
      while (predictedTick + 1 < frame.tick) {
        _step(predictedTick + 1 < expires ? held : NetInput.neutral);
      }
    }
    _step(frame.input);
    _previous = frame;
    local = simulation.save();
  }

  void _step(NetInput input) {
    simulation.step(
      ++predictedTick,
      List.unmodifiable([
        for (var index = 0; index < spec.maxPlayers; index++)
          index == slot ? input : NetInput.neutral,
      ]),
    );
  }

  NetPresentation<S> sample(int now) {
    final latest = _snapshots.last;
    final elapsedTicks =
        (now - receivedAt) * spec.tickRate / Duration.microsecondsPerSecond;
    _presentationTick = math.max(
      _presentationTick,
      math.min(
        latest.tick.toDouble(),
        latest.tick - spec.ticks.interpolationDelay + elapsedTicks,
      ),
    );
    var older = _snapshots.first;
    var newer = older;
    for (final snapshot in _snapshots) {
      newer = snapshot;
      if (snapshot.tick >= _presentationTick) break;
      older = snapshot;
    }
    final alpha = older.tick == newer.tick
        ? 0.0
        : ((_presentationTick - older.tick) / (newer.tick - older.tick)).clamp(
            0.0,
            1.0,
          );
    return NetPresentation(
      local: local,
      older: older.state,
      newer: newer.state,
      olderTick: older.tick,
      newerTick: newer.tick,
      alpha: alpha,
    );
  }
}
