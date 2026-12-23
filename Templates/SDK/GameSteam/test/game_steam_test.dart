import 'package:flutter_steamworks/flutter_steamworks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_steam/game_steam.dart';

class FakeApi extends FlutterSteamworks {
  bool available = true, stats = true, accepts = true;
  int count = 0;
  final calls = <String>[];
  @override
  Future<bool> initSteam(int appId) async {
    count++;
    return available;
  }

  @override
  Future<bool> requestCurrentStats() async => stats;
  @override
  Future<bool> setAchievement(String achievementId) async {
    calls.add('set $achievementId');
    return accepts;
  }

  @override
  Future<bool> clearAchievement(String achievementId) async {
    calls.add('clear $achievementId');
    return accepts;
  }

  @override
  Future<bool> storeStats() async {
    calls.add('store');
    return true;
  }
}

void main() {
  late FakeApi api;
  late GameSteam steam;
  SteamIdentity identity = (steamId: 987654, appId: 480, online: true);
  setUp(() {
    api = FakeApi();
    identity = (steamId: 987654, appId: 480, online: true);
    steam = GameSteam.forTesting(
      api,
      () => identity,
      query: (key) => {'A': true, 'B': false}[key],
    );
    addTearDown(steam.stopCallbacks);
  });
  test('coalesces init and refuses process-wide AppID changes', () async {
    expect(steam.requestedAppId, isNull);
    final first = steam.connect(480);
    expect(steam.requestedAppId, 480);
    expect(steam.connect(480), same(first));
    expect(() => steam.connect(481), throwsStateError);
    final status = await first;
    expect(status.online, isTrue);
    expect(status.toJson().toString(), isNot(contains('987654')));
    expect(() => steam.connect(481), throwsStateError);
    await steam.connect(480);
    expect(api.count, 1);
  });
  test('invalid id and failed initialization do not start a session', () async {
    expect(() => steam.connect(0), throwsRangeError);
    api.available = false;
    expect((await steam.connect(480)).connected, isFalse);
    api.available = true;
    expect((await steam.connect(480)).connected, isTrue);
  });
  test('rejects mismatched identity', () async {
    identity = (steamId: 987654, appId: 481, online: true);
    expect((await steam.connect(480)).connected, isFalse);
    expect(() => steam.isUnlocked('A'), throwsStateError);
    identity = (steamId: 0, appId: 480, online: true);
    expect((await steam.connect(480)).connected, isFalse);
  });
  test(
    'offline clients and unavailable stats are separate conditions',
    () async {
      identity = (steamId: 987654, appId: 480, online: false);
      api.stats = false;
      final state = await steam.connect(480);
      expect(state.connected, isTrue);
      expect(state.online, isFalse);
      expect(() => steam.isUnlocked('A'), throwsStateError);
    },
  );
  test('distinguish failure and locked without writing', () async {
    await steam.connect(480);
    expect(steam.isUnlocked('A'), isTrue);
    expect(steam.isUnlocked('B'), isFalse);
    expect(steam.isUnlocked('absent'), isNull);
    expect(() => steam.isUnlocked('A\x00B'), throwsArgumentError);
    expect(api.calls, isEmpty);
  });
  test('submits mutations in order and skips rejected writes', () async {
    await steam.connect(480);
    expect(await steam.submitAchievement('A'), isTrue);
    expect(await steam.submitAchievement('A', clear: true), isTrue);
    api.accepts = false;
    expect(await steam.submitAchievement('B'), isFalse);
    expect(api.calls, ['set A', 'store', 'clear A', 'store', 'set B']);
  });
}
