import 'package:kinetic_engine_3d/engine_3d.dart'
    show Animation, AnimationPlayer, Node;
import 'package:vector_math/vector_math.dart' show Matrix4;

import 'graph.dart';

/// Explicit ownership keeps actor placement, cameras and unrelated nodes
/// out of animation. Bind once, before starting playback.
class SceneRig3D {
  SceneRig3D(Map<String, Node> joints)
    : _nodes = Map.unmodifiable(joints),
      rest = Pose3D({
        for (final e in joints.entries)
          e.key: Joint3D(
            position: e.value.position,
            rotation: e.value.rotation,
            scale: e.value.scale,
          ),
      }) {
    if (joints.isEmpty || joints.values.toSet().length != joints.length) {
      throw ArgumentError('Supply a nonempty set of distinct nodes');
    }
  }

  /// Resolve named joints once. Imported GLB roots can share a name with
  /// an authored joint. Prefer the child in that case.
  factory SceneRig3D.bind(Node root, Iterable<String> names) {
    final nodes = <String, Node>{};
    final wanted = names.toSet();
    void visit(Node node) {
      if (wanted.contains(node.name)) {
        if (nodes.containsKey(node.name)) {
          throw ArgumentError('Ambiguous joint: ${node.name}');
        }
        nodes[node.name] = node;
      }
      for (final child in node.children) {
        visit(child);
      }
    }

    for (final child in root.children) {
      visit(child);
    }
    if (wanted.contains(root.name)) nodes.putIfAbsent(root.name, () => root);
    final missing = wanted.difference(nodes.keys.toSet());
    if (missing.isNotEmpty) throw ArgumentError('Missing joints: $missing');
    return SceneRig3D(nodes);
  }

  final Map<String, Node> _nodes;
  final Pose3D rest;

  /// Bind every intermediate transform. Roots must share one external frame.
  Skeleton3D skeleton() {
    final names = {for (final entry in _nodes.entries) entry.value: entry.key};
    final external = {
      for (final node in _nodes.values)
        if (!names.containsKey(node.parent)) node.parent,
    };
    if (external.length != 1) {
      throw ArgumentError(
        'Bind intermediate parents or use separate skeletons',
      );
    }
    return Skeleton3D({
      for (final e in _nodes.entries) e.key: names[e.value.parent],
    });
  }

  /// Bind the union of imported track targets and extra procedural joints.
  factory SceneRig3D.forClips(
    Node root,
    Iterable<Animation> clips, {
    Iterable<String> extraJoints = const [],
  }) => SceneRig3D.bind(root, {
    ...extraJoints,
    for (final clip in clips)
      for (final track in clip.channels) track.bindTarget.nodeName,
  });

  /// Sample imported TRS channels with the engine's own interpolators.
  /// A private, mesh-free node set prevents the scene pre-pass from
  /// playing the clip twice or overwriting procedural corrections.
  Motion3D clip(Animation animation) {
    final player = AnimationPlayer();
    final root = Node();
    final proxies = <String, Node>{};
    final properties = <String, Set<String>>{};
    for (final channel in animation.channels) {
      final key = channel.bindTarget;
      final name = key.nodeName, property = key.property.name;
      if (!const {'translation', 'rotation', 'scale'}.contains(property)) {
        throw UnsupportedError('Expected TRS tracks, got $name.$property');
      }
      final joint = rest[name];
      properties.putIfAbsent(name, () => {}).add(property);
      proxies.putIfAbsent(name, () {
        final node = Node(name: name)
          ..scale = joint.scale
          ..rotation = joint.rotation
          ..position = joint.position;
        root.add(node);
        return node;
      });
    }
    if (proxies.isEmpty || proxies.containsKey('')) {
      throw ArgumentError('Expected named animation targets');
    }
    final clip = player.createAnimationClip(animation, root);
    return (phase, output) {
      clip.seek(phase * animation.endTime);
      player.update(0);
      for (final name in proxies.keys) {
        final node = proxies[name]!,
            target = output[name],
            keys = properties[name]!;
        if (keys.contains('translation')) {
          target.position.setFrom(node.position);
        }
        if (keys.contains('rotation')) target.rotation.setFrom(node.rotation);
        if (keys.contains('scale')) target.scale.setFrom(node.scale);
      }
    };
  }

  /// Write a graph result to its owned joints. Null denotes a skipped frame.
  void apply(Pose3D? pose) {
    if (pose == null) return;
    for (final name in _nodes.keys) {
      final joint = pose[name], node = _nodes[name]!;
      // A single transform write avoids dirtying the subtree three times.
      // Keep the authored decomposition for mirrored and zero-scale axes.
      final scale = joint.scale;
      if (scale.x > 0 && scale.y > 0 && scale.z > 0) {
        node.localTransform = Matrix4.compose(
          joint.position,
          joint.rotation,
          scale,
        );
      } else {
        node
          ..scale = scale
          ..rotation = joint.rotation
          ..position = joint.position;
      }
    }
  }

  void reset() => apply(rest);
}
