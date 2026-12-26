import '../lib/toy/interaction.dart';

Future<T> expectError<T extends Object>(Future<void> action) async {
  try {
    await action;
  } on T catch (error) {
    return error;
  }
  throw StateError('Expected $T');
}

const bv = 'BV17x411w7KC';
const ref = ToyVideoRef.bvid(bv);

Future<void> main() async {
  for (final mid in ['', '0', '-1', '1.2', '1' * 21, 'https://example.com']) {
    await expectError<ArgumentError>(ToyInteraction.openSpace(mid: mid));
  }
  await expectError<ArgumentError>(ToyInteraction.openVideo(bvid: 'BV1'));
  await expectError<ArgumentError>(
    Future.sync(
      () => ToyInteractionUnlock(requireFollow: false, onUnlock: () {}),
    ),
  );
  await expectError<ArgumentError>(
    Future.sync(() => ToyInteractionUnlock(likeBvid: 'bad', onUnlock: () {})),
  );
  final query = ToyInteraction.getVideoUserActions;
  final relation = ToyInteraction.getAuthorRelation;
  await expectError<ArgumentError>(query());
  await expectError<ArgumentError>(query(aids: [1], videos: [ref]));
  for (final aids in <List<int>>[
    [],
    [0],
    [-1],
    [9007199254740992],
    List.filled(51, 1),
  ]) {
    await expectError<ArgumentError>(query(aids: aids));
  }
  for (final videos in <List<ToyVideoRef>>[
    [],
    List.filled(51, ref),
    [const ToyVideoRef.aid(0)],
    [const ToyVideoRef.bvid('BV1000000000')],
    [const ToyVideoRef.bvid('bv17x411w7KC')],
  ]) {
    await expectError<ArgumentError>(query(videos: videos));
  }
  if (!const bool.fromEnvironment('BILIBILI_TOY') ||
      !const bool.fromEnvironment('dart.library.js_interop')) {
    for (final call in [
      ToyInteraction.openSpace(mid: '123456'),
      ToyInteraction.openVideo(bvid: bv),
      relation(),
      query(videos: [ref]),
    ]) {
      final error = await expectError<ToyInteractionException>(call);
      assert(error.type == 'unavailable');
    }
    return;
  }

  final author = await relation();
  final data = author.data!;
  assert(author.status == 'ok' && data.isFollowing && !data.isAuthor);
  assert(data.isOldFan && data.hasFanMedal && !data.isCharging);
  assert(data.fanMedalName == '玩家' && data.fanMedalLevel == 8);
  assert(data.isFanMedalActive == false && data.followTime == 12345);
  final no = (await relation()).data!;
  assert(!no.isFollowing && no.followTime == null && no.fanMedalName == null);
  for (final status in ['unauthorized', 'unsupported', 'denied']) {
    final blocked = await relation();
    assert(blocked.status == status && blocked.data == null);
  }
  final invalid = await expectError<ToyInteractionException>(relation());
  assert(invalid.type == 'invalid_response');
  final mixed = await query(videos: [ref, const ToyVideoRef.aid(42)]);
  assert(mixed.status == 'partial');
  final liked = mixed.items.first;
  assert(liked.bvid == bv && liked.ref?.bvid == bv && liked.liked == true);
  assert(liked.favorited == false && liked.coinCount == 2);
  final missing = mixed.items.last;
  assert(missing.status == 'author_mismatch' && missing.ref?.aid == 42);
  assert(
    missing.liked == null &&
        missing.favorited == null &&
        missing.coinCount == null,
  );
  final list = await query(aids: List.generate(50, (i) => i + 1));
  assert(list.status == 'ok' && list.items.length == 50);
  assert(list.items.first.liked == false && list.items.first.coinCount == 0);
  final guest = await query(aids: [2]);
  assert(guest.status == 'unauthorized' && guest.items.isEmpty);
  for (final aid in [3, 4, 5]) {
    final error = await expectError<ToyInteractionException>(
      query(aids: [aid]),
    );
    assert(error.type == 'invalid_response');
  }
  final busy = await expectError<ToyInteractionException>(query(aids: [6]));
  assert(
    busy.type == 'http_error' && busy.code == 307044 && busy.message == 'Busy',
  );
  print('interaction OK');
}
