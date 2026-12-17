import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'coralCay/main.dart' show CoralCay;
import 'fourSeasons/main.dart' show FourSeasons;
import 'giantTreehouse/main.dart' show TreehouseView;
import 'infiniteReef/main.dart' show InfiniteReef;
import 'lighting2D/main.dart' show LightingDemo;
import 'moonlightSalvo/main.dart' show NightDemo;
import 'paperCity/main.dart' show PaperCityDemo;
import 'paperCourier/main.dart' show PaperCourier;
import 'qingchengRain/main.dart' show QingchengRain;
import 'sakuraCrossing/main.dart' show StreetDemo;
import 'tidelightIsle/main.dart' show TidelightIsle;
import 'tugSpirit/main.dart' show SpiritDemo;
import 'vikingLongship/main.dart' show Northbound;
import 'voxelWoodland/main.dart' show WoodlandView;
import 'water/main.dart' show WaterDemo;

// A packaged Dart app cannot import a source file by its path at runtime.
// Widget configurations are const. Scene state only mounts on navigation.
const scenes = <String, (String, Widget)>{
  'water': ('星落湖面', WaterDemo()),
  'sakuraCrossing': ('樱花商店街', StreetDemo()),
  'tugSpirit': ('琥珀精灵', SpiritDemo()),
  'moonlightSalvo': ('月下焰火', NightDemo()),
  'voxelWoodland': ('体素森林', WoodlandView()),
  'vikingLongship': ('维京长船', Northbound()),
  'giantTreehouse': ('巨树树屋', TreehouseView()),
  'tidelightIsle': ('驮光屿', TidelightIsle()),
  'fourSeasons': ('四季小树', FourSeasons()),
  'paperCity': ('纸上都市', PaperCityDemo()),
  'qingchengRain': ('雨后青城山', QingchengRain()),
  'infiniteReef': ('无尽珊瑚海', InfiniteReef()),
  'paperCourier': ('纸片信使', PaperCourier()),
  'coralCay': ('珊瑚灯塔岛', CoralCay()),
  'lighting2D': ('萤火遗庭 · 2D 光照', LightingDemo()),
};

class Brief {
  const Brief(this.id, this.title, this.description, this.preview, this.scene);

  final String id, title, description, preview;
  final Widget? scene;

  static Future<List<Brief>> load(AssetBundle bundle) async {
    final source = await bundle.loadString('assets/briefs/briefs.json');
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
            'assets/briefs/${data['screenshotPath']}',
            match?.$2,
          );
        })
        .toList(growable: false);
  }
}
