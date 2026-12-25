import '../lib/toy/text.dart';

Future<T> expectError<T extends Object>(Future<void> action) async {
  try {
    await action;
  } on T catch (error) {
    return error;
  }
  throw StateError('Expected $T');
}

const question = (role: ToyChatRole.user, content: '下一步？');

Future<void> main() async {
  await expectError<ArgumentError>(ToyText.checkInputSafety(text: ''));
  await expectError<ArgumentError>(ToyText.checkInputSafety(text: '拼' * 5462));
  for (final scene in ['中文', 'a' * 65, 'a\n']) {
    await expectError<ArgumentError>(
      ToyText.checkInputSafety(text: 'a', scene: scene),
    );
  }
  for (final messages in <List<ToyChatMessage>>[
    [],
    [(role: ToyChatRole.system, content: 'test')],
    [(role: ToyChatRole.user, content: ' ')],
    List.filled(51, question),
    [(role: ToyChatRole.user, content: 'x' * 20001)],
  ]) {
    await expectError<ArgumentError>(ToyText.llmChat(messages: messages));
  }
  for (final t in [-0.1, 2.1, double.nan]) {
    await expectError<RangeError>(
      ToyText.llmChat(messages: [question], temperature: t),
    );
  }
  for (final n in [0, 2049]) {
    await expectError<RangeError>(
      ToyText.llmChat(messages: [question], maxTokens: n),
    );
  }
  if (!const bool.fromEnvironment('BILIBILI_TOY') ||
      !const bool.fromEnvironment('dart.library.js_interop')) {
    assert(
      !await ToyText.supportsInputSafety() && !await ToyText.supportsChat(),
    );
    await expectError<ToyTextException>(ToyText.checkInputSafety(text: 'test'));
    await expectError<ToyTextException>(ToyText.llmChat(messages: [question]));
    return;
  }

  assert(await ToyText.supportsInputSafety());
  final valid = await ToyText.checkInputSafety(text: '好', scene: 'game:chat.1');
  assert(valid.passed);
  final rejected = await ToyText.checkInputSafety(text: 'reject');
  assert(!rejected.passed && rejected == ToyInputSafety.rejected);
  for (final text in ['offline', 'malformed', 'contradictory']) {
    final result = await ToyText.checkInputSafety(text: text);
    assert(!result.passed && result == ToyInputSafety.unavailable);
  }
  final error = await expectError<ToyTextException>(
    ToyText.checkInputSafety(text: 'busy'),
  );
  assert(error.code == 307044 && error.type == 'http_error');
  final login = await expectError<ToyTextException>(
    ToyText.checkInputSafety(text: 'guest'),
  );
  assert(login.type == 'not_logged_in');

  assert(await ToyText.supportsChat());
  final reply = await ToyText.llmChat(
    messages: [
      (role: ToyChatRole.system, content: '简答'),
      (role: ToyChatRole.assistant, content: '你好'),
      question,
    ],
    maxTokens: 128,
    temperature: 0,
  );
  assert(reply.content == '旋转' && reply.finishReason == 'stop');
  assert(reply.usage == (inputTokens: 10, outputTokens: 2));
  final quota = await expectError<ToyTextException>(
    ToyText.llmChat(messages: [question]),
  );
  assert(quota.llmCode == 'up_quota_exceeded' && quota.message == 'Quota');
  final bad = await expectError<ToyTextException>(
    ToyText.llmChat(messages: [question]),
  );
  assert(bad.type == 'invalid_response');
  print('text OK');
}
