// Compiled and run against the browser double in interaction.test.mjs.
import 'dart:js_interop';

import '../lib/toy/interaction.dart';

@JS()
external set mode(String value);
@JS()
external void showOnly();
@JS()
external void returnToToy();
@JS()
external void restoreFromCache();

Future<void> settle(ToyInteractionUnlock gate) async {
  while (gate.busy) {
    await Future<void>.delayed(Duration.zero);
  }
}

Future<void> main() async {
  const bv = 'BV17x411w7KC';
  var grants = 0;
  void grant() => grants++;
  final gate = ToyInteractionUnlock(likeBvid: bv, onUnlock: grant);
  assert(!gate.busy && !gate.unlocked);
  final first = gate.openSpace(mid: '123');
  await gate.openVideo(); // Ignore taps while navigation is pending.
  await first;
  showOnly();
  assert(!gate.busy && gate.following == null);
  returnToToy();
  assert(gate.busy);
  await gate.check();
  await settle(gate);
  assert(gate.following == true && gate.liked == false && !gate.unlocked);
  returnToToy(); // A subsequent unrelated switch must do nothing.

  mode = 'like';
  await gate.openVideo();
  restoreFromCache();
  await settle(gate);
  assert(gate.following == false && gate.liked == true && !gate.unlocked);

  mode = 'reject';
  await gate.openVideo();
  assert(gate.error?.type == 'unsupported');
  returnToToy();
  await settle(gate);
  mode = 'guest';
  await gate.check();
  assert(gate.error?.type == 'unauthorized' && gate.liked == null);
  mode = 'busy';
  await gate.check();
  assert(gate.error?.code == 307044 && !gate.unlocked);
  mode = 'wrong';
  await gate.check();
  assert(gate.error?.type == 'invalid_response');
  mode = 'partial';
  await gate.check();
  assert(gate.error?.type == 'partial' && grants == 0);

  mode = 'early';
  await gate.openVideo();
  assert(gate.unlocked && gate.error == null && grants == 1);
  await gate.check();
  await gate.openVideo();
  returnToToy();
  assert(grants == 1);
  gate.dispose();

  final follow = ToyInteractionUnlock(onUnlock: grant);
  await follow.openSpace(mid: '123');
  assert(follow.unlocked && grants == 2);
  follow.dispose();
  final like = ToyInteractionUnlock(
    requireFollow: false,
    likeBvid: bv,
    onUnlock: grant,
  );
  await like.openVideo();
  assert(like.unlocked && grants == 3);
  like.dispose();
  final restored = ToyInteractionUnlock(
    initiallyUnlocked: true,
    onUnlock: grant,
  );
  await restored.check();
  assert(restored.unlocked && grants == 3);
  restored.dispose();

  mode = 'follow';
  final last = ToyInteractionUnlock(likeBvid: bv, onUnlock: grant);
  await last.openVideo();
  await last.check(); // Manual fallback consumes the pending trip.
  returnToToy();
  await settle(last);
  await last.openVideo();
  last.dispose();
  returnToToy();
  mode = 'both';
  final closing = ToyInteractionUnlock(likeBvid: bv, onUnlock: grant);
  final pending = closing.check();
  closing.dispose();
  await pending;
  assert(grants == 3);
  print('interaction OK');
}
