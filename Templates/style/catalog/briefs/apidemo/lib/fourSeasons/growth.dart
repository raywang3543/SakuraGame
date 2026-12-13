import 'dart:math';
import 'dart:typed_data';

import 'package:vector_math/vector_math.dart';

import 'cycle.dart';
import 'forms.dart';

// Leaf _clusters are shared anchors for both the little leaves and blossoms.
class _Cluster {
  _Cluster(List row)
    : origin = xyz(row, 0),
      rotation = orientation(row, 3),
      size = xyz(row, 7),
      tint = row[10].toDouble(),
      warmth = row[11].toDouble(),
      life = row[12].toDouble(),
      phase = row[13].toDouble();
  final Vector3 origin, size;
  final Quaternion rotation;
  final double tint, warmth, life, phase;
  final center = Vector3.zero();
  double growth = 0;

  void place(Season s, Matrix4 m) {
    growth = max(.001, smooth(life - .088, life + .19, s.leaves));
    final a = s.angle;
    center.setValues(
      origin.x + .02 * sin(2 * a + phase) + .01 * sin(3 * a - phase * 1.21),
      origin.y,
      origin.z + .016 * sin(2 * a + phase * 1.33),
    );
    m.setFromTranslationRotationScale(center, rotation, size * growth);
  }
}

class _Attachment {
  _Attachment(List row)
    : parent = row[0],
      offset = xyz(row, 1),
      rotation = orientation(row, 4),
      size = row[8].toDouble(),
      variation = row[9].toDouble();
  final int parent;
  final Vector3 offset;
  final Quaternion rotation;
  final double size, variation;
}

class _Particle {
  _Particle(Forms forms, List row)
    : frames = forms.floats(row[0], row[1]),
      start = row[2].toDouble(),
      span = row[3].toDouble(),
      size = row[4].toDouble(),
      phase = row[5].toDouble(),
      swing = row[6].toDouble(),
      rotation = orientation(row, 7),
      landing = row[11].toDouble(),
      rest = orientation(row, 12);
  final Float32List frames;
  final double start, span, size, phase, swing, landing;
  final Quaternion rotation, rest;

  bool place(String kind, double t, Matrix4 m) {
    final age = (t - start) % year;
    if (age >= span) {
      m.setTranslationRaw(0, -500, 0);
      return false;
    }
    // Positions were integrated against the uneven soil, snow and pond
    // at 48 Hz. Sampling by age keeps jumps between seasons deterministic.
    final frame = age * 48,
        index = frame.floor() * 3,
        f = frame - frame.floor();
    final p = xyz(frames, index) * (1 - f) + xyz(frames, index + 3) * f;
    final snow = kind == 'flake' || kind == 'grain';
    final persist = switch (kind) {
      'petal' => 1 - smooth(2.7, 3.47, t),
      'leaf' => 1 - .85 * smooth(8.71, 10.18, t),
      _ => 1 - smooth(10.48, 11.72, t > 6 ? t : t + year),
    };
    final scale = max(
      .00001,
      size *
          persist *
          smooth(0, snow ? .28 : .17, age) *
          (1 - smooth(span - (snow ? .62 : .46), span, age)),
    );
    final a = age * swing;
    var q =
        rotation *
        Quaternion.axisAngle(Vector3(1, 0, 0), .48 * sin(a + phase)) *
        Quaternion.axisAngle(Vector3(0, 1, 0), a * .56 + phase) *
        Quaternion.axisAngle(Vector3(0, 0, 1), .86 * cos(a * .78 + phase));
    if (landing >= 0 && age >= landing - .105) {
      final blend = smooth(landing - .105, landing, age);
      final dot = q.x * rest.x + q.y * rest.y + q.z * rest.z + q.w * rest.w;
      q = (q.scaled(1 - blend) + rest.scaled(dot < 0 ? -blend : blend))
          .normalized();
    }
    m.setFromTranslationRotationScale(
      p,
      q,
      kind == 'petal'
          ? Vector3(.6 * scale, scale, .18 * scale)
          : Vector3.all(scale),
    );
    return true;
  }
}

class Growth {
  Growth(this.forms)
    : _clusters = [for (final row in forms.layout['clusters']) _Cluster(row)],
      _mounts = {
        for (final name in ['sprigs', 'flowers'])
          name: [for (final row in forms.layout[name]) _Attachment(row)],
      },
      _particles = {
        for (final MapEntry entry in (forms.layout['weather'] as Map).entries)
          entry.key: [for (final row in entry.value) _Particle(forms, row)],
      };

  final Forms forms;
  final List<_Cluster> _clusters;
  final Map<String, List<_Attachment>> _mounts;
  final Map<String, List<_Particle>> _particles;

  void _place(String key, void Function(int, Matrix4) place) {
    forms.batches[key]!.updateInstanceTransforms((matrices) {
      for (int i = 0; i < matrices.length; i++) {
        place(i, matrices[i]);
      }
    }, recomputeWinding: false);
  }

  void update(Season s) {
    final nodes = forms.nodes;
    nodes['canopy']!.visible = nodes['sprigs']!.visible = s.leaves > .01;
    nodes['flowers']!.visible = s.bloom > .1;
    nodes['snow']!.visible = s.snow > .27;
    nodes['icing']!.visible = s.snow > .13;
    for (final entry in nodes.entries) {
      if (entry.key.startsWith('crack')) entry.value.visible = s.ice > .35;
    }
    if (nodes['canopy']!.visible) {
      _place('canopy', (i, m) {
        final c = _clusters[i];
        c.place(s, m);
        forms.batches['canopy']!.setInstanceColor(
          i,
          s.leafTint(c.tint, c.warmth * .78),
        );
      });
      for (final name in _mounts.keys) {
        if (!nodes[name]!.visible) continue;
        _place(name, (i, m) {
          final item = _mounts[name]![i], c = _clusters[item.parent];
          final pos = c.center + item.offset * c.growth;
          final w = item.size * c.growth;
          if (name == 'flowers') {
            final opened = smooth(
              item.variation,
              item.variation + .32,
              s.bloom,
            );
            final r = max(.001, w * opened);
            m.setFromTranslationRotationScale(
              pos,
              item.rotation,
              Vector3(r, r, (.49 + .51 * opened) * r),
            );
          } else {
            m.setFromTranslationRotationScale(
              pos,
              item.rotation,
              Vector3(1.12 * w, w, w),
            );
            forms.batches[name]!.setInstanceColor(
              i,
              s.leafTint(item.variation, c.warmth * .37, light: 1.1),
            );
          }
        });
      }
    }
    if (nodes['snow']!.visible) {
      _place('snow', (i, m) {
        final List row = forms.layout['snow'][i];
        final double reveal = row[10];
        final r = max(.001, smooth(reveal, reveal + .3, s.snow));
        final p = xyz(row, 0)..y += row[11] * (.69 + .31 * r);
        m.setFromTranslationRotationScale(
          p,
          orientation(row, 3),
          xyz(row, 7) * r,
        );
      });
    }
    for (final entry in _particles.entries) {
      var visible = false;
      _place(entry.key, (i, m) {
        if (entry.value[i].place(entry.key, s.t, m)) visible = true;
      });
      nodes[entry.key]!.visible = visible;
    }
  }
}
