import 'package:kinetic_engine_3d/engine_3d.dart' show VegetationTerrain;

import 'graph.dart';

/// A centred, untransformed tile. Transform custom queries in the caller.
GroundQuery3D terrainGround3D(VegetationTerrain terrain) => (x, z) {
  final y = terrain.heightAt(x, z);
  if (y == null) return null;
  return GroundHit3D(y, terrain.normalAt(x, z)!);
};
