const folder = 'lib/adaptiveMusic/audio';
const loop = 102.4;
const fadeMs = 420;
const tracks = [
  ('city', '城市主题', '低弦 · 钢琴'),
  ('roof', '屋顶律动', '拨弦 · 步伐'),
  ('flight', '飞行旋律', '圆号 · 快弦'),
  ('threat', '威胁低音', '低音 · 鼓点'),
  ('assault', '交战节奏', '战鼓 · 弦乐'),
  ('crest', '高潮合奏', '铜管 · 合唱'),
];

enum MusicState {
  city('城区漫步', [1.25, 0, 0, 0, 0, 0]),
  roof('屋顶移动', [1, .94, 0, 0, 0, 0]),
  flight('高速飞行', [.86, .9, .93, 0, 0, 0]),
  threat('接近巨人', [0, 0, 0, 1.04, 0, 0]),
  assault('正面交战', [0, 0, 0, .9, .88, 0]),
  crest('战斗高潮', [0, 0, 0, .81, .84, .94]);

  const MusicState(this.label, this.gains);
  final String label;
  final List<double> gains;
  bool get battle => switch (this) {
    city || roof || flight => false,
    threat || assault || crest => true,
  };
}
