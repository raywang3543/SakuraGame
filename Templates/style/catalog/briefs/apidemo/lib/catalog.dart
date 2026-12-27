import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'adaptiveMusic/main.dart' as adaptive_music;
import 'coralCay/main.dart' as coral_cay;
import 'fourSeasons/main.dart' as four_seasons;
import 'giantTreehouse/main.dart' as giant_treehouse;
import 'infiniteReef/main.dart' as infinite_reef;
import 'lighting2D/main.dart' as lighting2_d;
import 'moonlightSalvo/main.dart' as moonlight_salvo;
import 'paperCity/main.dart' as paper_city;
import 'paperCourier/main.dart' as paper_courier;
import 'qingchengRain/main.dart' as qingcheng_rain;
import 'roadPulse/main.dart' as road_pulse;
import 'sakuraCrossing/main.dart' as sakura_crossing;
import 'shrineShell/main.dart' as shrine_shell;
import 'spriteStack/main.dart' as sprite_stack;
import 'tidelightIsle/main.dart' as tidelight_isle;
import 'tugSpirit/main.dart' as tug_spirit;
import 'vikingLongship/main.dart' as viking_longship;
import 'voxelWoodland/main.dart' as voxel_woodland;
import 'water/main.dart' as water;
import 'yanhuiFord/main.dart' as yanhui_ford;

// A packaged Dart app cannot import a source file by its path at runtime.
// Widget configurations are const. Scene state only mounts on navigation.
const scenes = <String, (String, Widget, {VoidCallback launch})>{
  'water': ('星落湖面', water.WaterDemo(), launch: water.main),
  'sakuraCrossing': (
    '樱花商店街',
    sakura_crossing.StreetDemo(),
    launch: sakura_crossing.main,
  ),
  'tugSpirit': ('琥珀精灵', tug_spirit.SpiritDemo(), launch: tug_spirit.main),
  'moonlightSalvo': (
    '月下焰火',
    moonlight_salvo.NightDemo(),
    launch: moonlight_salvo.main,
  ),
  'voxelWoodland': (
    '体素森林',
    voxel_woodland.WoodlandView(),
    launch: voxel_woodland.main,
  ),
  'vikingLongship': (
    '维京长船',
    viking_longship.Northbound(),
    launch: viking_longship.main,
  ),
  'giantTreehouse': (
    '巨树树屋',
    giant_treehouse.TreehouseView(),
    launch: giant_treehouse.main,
  ),
  'tidelightIsle': (
    '驮光屿',
    tidelight_isle.TidelightIsle(),
    launch: tidelight_isle.main,
  ),
  'fourSeasons': (
    '四季小树',
    four_seasons.FourSeasons(),
    launch: four_seasons.main,
  ),
  'paperCity': ('纸上都市', paper_city.PaperCityDemo(), launch: paper_city.main),
  'qingchengRain': (
    '雨后青城山',
    qingcheng_rain.QingchengRain(),
    launch: qingcheng_rain.main,
  ),
  'infiniteReef': (
    '无尽珊瑚海',
    infinite_reef.InfiniteReef(),
    launch: infinite_reef.main,
  ),
  'paperCourier': (
    '纸片信使',
    paper_courier.PaperCourier(),
    launch: paper_courier.main,
  ),
  'coralCay': ('珊瑚灯塔岛', coral_cay.CoralCay(), launch: coral_cay.main),
  'lighting2D': (
    '萤火遗庭 · 2D 光照',
    lighting2_d.LightingDemo(),
    launch: lighting2_d.main,
  ),
  'spriteStack': (
    '沙丘拉力 · 精灵堆叠',
    sprite_stack.SpriteStackDemo(),
    launch: sprite_stack.main,
  ),
  'yanhuiFord': (
    '墨战 · 雁回渡',
    yanhui_ford.YanhuiFord(),
    launch: yanhui_ford.main,
  ),
  'adaptiveMusic': (
    '动态分轨配乐',
    adaptive_music.AdaptiveMusic(),
    launch: adaptive_music.main,
  ),
  'shrineShell': (
    '春日神社 · 曲面拼图',
    shrine_shell.ShrineShell(),
    launch: shrine_shell.main,
  ),
  'roadPulse': ('夜驰电台 · 路况配乐', road_pulse.RoadPulse(), launch: road_pulse.main),
};

class Brief {
  const Brief(this.id, this.title, this.description, this.preview, this.scene);

  final String id, title, description, preview;
  final Widget? scene;

  static Future<List<Brief>> load(AssetBundle bundle) async {
    final source = await bundle.loadString('../briefs.json');
    final catalog = jsonDecode(source) as Map<String, dynamic>;
    return catalog.entries
        .map((entry) {
          final id = entry.key;
          final data = entry.value as Map<String, dynamic>;
          final match = data['codePath'] == 'apidemo/lib/$id/main.dart'
              ? scenes[id]
              : null;
          return Brief(
            id,
            match?.$1 ?? id,
            data['description'] as String,
            '../${data['screenshotPath']}',
            match?.$2,
          );
        })
        .toList(growable: false);
  }
}
