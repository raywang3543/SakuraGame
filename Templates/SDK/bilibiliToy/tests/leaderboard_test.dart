// Run with assertions enabled. The Node harness supplies the browser SDK.
import '../lib/toy/leaderboard.dart';

Future<void> expectError<T extends Object>(Future<void> action) async {
  try {
    await action;
  } on T {
    return;
  }
  throw StateError('Expected $T');
}

Future<void> main() async {
  await expectError<RangeError>(ToyLeaderboard.submitScore(score: 16777216));
  await expectError<RangeError>(ToyLeaderboard.submitScore(score: -16777217));
  await expectError<RangeError>(ToyLeaderboard.getRankList(board: 0));
  await expectError<RangeError>(ToyLeaderboard.getRankList(limit: 101));
  await expectError<RangeError>(ToyLeaderboard.clearScore(boards: [1, 6]));
  await expectError<ArgumentError>(ToyLeaderboard.clearScore(boards: []));

  if (!const bool.fromEnvironment('BILIBILI_TOY') ||
      !const bool.fromEnvironment('dart.library.js_interop')) {
    await expectError<ToyRankException>(ToyLeaderboard.getRankList());
    return;
  }

  final best = await ToyLeaderboard.submitScore(board: 5, score: -16777216);
  assert(best == 16777215);
  final list = await ToyLeaderboard.getRankList();
  assert(list.single == (rank: 1, score: -7, nickname: '花', avatar: '//a'));
  final board = await ToyLeaderboard.getRankInfo(
    period: ToyRankPeriod.week,
    limit: 1,
  );
  assert(board.total == 315 && board.list.single == list.single);
  final legacy = await ToyLeaderboard.getRankInfo(
    board: 2,
    period: ToyRankPeriod.day,
  );
  assert(legacy.total == null && legacy.list.isEmpty);
  final mine = await ToyLeaderboard.getMyRank(period: ToyRankPeriod.month);
  assert(mine.ranked && mine.score == 0 && mine.rank == 3);
  final missing = await ToyLeaderboard.getMyRank();
  assert(!missing.ranked && missing.score == 0);
  await ToyLeaderboard.clearScore(boards: [5, 1, 5]);
  try {
    await ToyLeaderboard.getRankInfo(board: 3);
    throw StateError('Expected rate limit error');
  } on ToyRankException catch (error) {
    assert(error.type == 'http_error' && error.code == 307044);
    assert(error.message == 'Slow down');
  }
  await expectError<ToyRankException>(ToyLeaderboard.getRankList(board: 4));
  print('leaderboard OK');
}
