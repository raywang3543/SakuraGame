// Run on the VM and in charge.test.mjs with a simulated browser SDK.
import 'dart:async';

import '../lib/toy/charge.dart';

Future<void> expectError<T extends Object>(Future<void> action) async {
  try {
    await action;
  } on T {
    return;
  }
  throw StateError('Expected $T');
}

Future<void> main() async {
  await expectError<RangeError>(ToyCharge.getChargeUnlock(minPrice: 0));
  await expectError<RangeError>(ToyCharge.openChargePanel(minPrice: -1));
  await expectError<RangeError>(ToyCharge.openChargePanel(minPrice: 1000001));

  if (!const bool.fromEnvironment('BILIBILI_TOY') ||
      !const bool.fromEnvironment('dart.library.js_interop')) {
    await expectError<ToyChargeException>(
      ToyCharge.getChargeUnlock(minPrice: 1),
    );
    await expectError<ToyChargeException>(
      ToyCharge.openChargePanel(minPrice: 1),
    );
    assert(ToyCharge.onChargeUnlockChange((_) {}) == null);
    return;
  }

  final first = await ToyCharge.getChargeUnlock(minPrice: 600);
  assert(first.status == 'ok' && first.unlocked == false);
  final changes = <ToyChargeUnlock>[];
  final received = Completer<void>();
  final off = ToyCharge.onChargeUnlockChange((value) {
    changes.add(value);
    if (changes.length == 2) received.complete();
  })!;
  await ToyCharge.openChargePanel(minPrice: 600);
  // The fixture emits a change independently of the panel promise.
  await received.future;
  assert(changes.length == 2);
  assert(changes.first.unlocked == true);
  assert(changes.last.status == 'denied' && changes.last.unlocked == null);
  off();

  final granted = await ToyCharge.getChargeUnlock(minPrice: 1);
  assert(granted.unlocked == true);
  final guest = await ToyCharge.getChargeUnlock(minPrice: 1200);
  assert(guest.status == 'unauthorized' && guest.unlocked == null);
  final malformed = await ToyCharge.getChargeUnlock(minPrice: 1000000);
  assert(malformed.status == 'invalid_response' && malformed.unlocked == null);
  try {
    await ToyCharge.openChargePanel(minPrice: 1800);
    throw StateError('Expected rate limit error');
  } on ToyChargeException catch (e) {
    assert(e.code == 307044 && e.type == 'http_error' && e.message == 'Busy');
  }
  print('charge OK');
}
