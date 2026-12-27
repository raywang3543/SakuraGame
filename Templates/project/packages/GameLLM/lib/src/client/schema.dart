import 'models.dart';

/// Compile once at registration. Only a portable, bounded JSON Schema subset
/// can be passed through to a model or used to validate game actions.
class ToolArgumentSchema {
  ToolArgumentSchema(JsonObject schema)
    : json = freezeJson(schema) as JsonObject {
    if (json['type'] != 'object') {
      throw ArgumentError('Expected an object at the root.');
    }
    _root = _Rule(json, 0);
  }
  final JsonObject json;
  late final _Rule _root;
  bool get isStrictCompatible => _root.strict;
  List<String> validate(Object? arguments) =>
      _root.errors(arguments, r'$').toList();
}

class _Rule {
  static const _names = {
    'string',
    'number',
    'boolean',
    'array',
    'object',
    'integer',
    'null',
  };
  static const _limits = {'minItems', 'maxItems', 'minLength', 'maxLength'};
  static const _allowed = {
    'type',
    'description',
    'title',
    'items',
    'properties',
    'additionalProperties',
    'required',
    'anyOf',
    'oneOf',
    'const',
    'enum',
    'minimum',
    'maximum',
    ..._limits,
  };

  final JsonObject spec;
  final properties = <String, _Rule>{};
  final variants = <String, List<_Rule>>{};
  final requiredKeys = <String>{};
  final types = <String>{};
  _Rule? element;
  _Rule(this.spec, int depth) {
    if (depth > 20 || !_allowed.containsAll(spec.keys)) {
      throw ArgumentError('Unsupported or excessively nested schema.');
    }
    Never invalid(String field) =>
        throw ArgumentError('Invalid schema field $field.');
    _Rule nested(Object? value) =>
        value is JsonObject ? _Rule(value, depth + 1) : invalid('subschema');
    List array(String name) {
      final value = spec[name];
      return value is List && value.isNotEmpty ? value : invalid(name);
    }

    if (spec.containsKey('type')) {
      final t = spec['type'];
      final names = t is String ? [t] : array('type');
      for (final name in names) {
        if (name is! String || !_names.contains(name)) invalid('type');
        types.add(name);
      }
    } else if (!spec.keys.any(
      const {'const', 'enum', 'anyOf', 'oneOf'}.contains,
    )) {
      invalid('type');
    }
    if (spec.containsKey('enum')) array('enum');
    if (spec.containsKey('items')) element = nested(spec['items']);
    if (spec.containsKey('properties')) {
      final props = spec['properties'];
      if (props is! JsonObject) invalid('properties');
      props.forEach((key, value) => properties[key] = nested(value));
    }
    if (spec.containsKey('required')) {
      final keys = spec['required'];
      if (keys is! List) invalid('required');
      for (final key in keys) {
        if (key is! String ||
            !properties.containsKey(key) ||
            !requiredKeys.add(key)) {
          invalid('required');
        }
      }
    }
    if (spec.containsKey('additionalProperties') &&
        spec['additionalProperties'] is! bool) {
      invalid('additionalProperties');
    }
    for (final field in spec.keys) {
      final value = spec[field];
      if (_limits.contains(field) && (value is! int || value < 0)) {
        invalid(field);
      }
      if ((field == 'minimum' || field == 'maximum') && value is! num) {
        invalid(field);
      }
      if (field == 'anyOf' || field == 'oneOf') {
        variants[field] = array(field).map(nested).toList();
      }
    }
  }

  bool get strict {
    if (spec.containsKey('const') || variants.containsKey('oneOf')) {
      return false;
    }
    if (types.contains('object') &&
        (spec['additionalProperties'] != false ||
            requiredKeys.length != properties.length)) {
      return false;
    }
    if (types.contains('array') && element == null) return false;
    return (element?.strict ?? true) &&
        properties.values.every((r) => r.strict) &&
        variants.values.expand((v) => v).every((r) => r.strict);
  }

  static bool _same(Object? a, Object? b) {
    if (a is List && b is List) {
      return a.length == b.length &&
          a.indexed.every((v) => _same(v.$2, b[v.$1]));
    }
    if (a is Map && b is Map) {
      return a.length == b.length &&
          a.keys.every((k) => b.containsKey(k) && _same(a[k], b[k]));
    }
    return a == b;
  }

  Iterable<String> errors(Object? value, String path) sync* {
    final matches = switch (value) {
      null => types.contains('null'),
      bool() => types.contains('boolean'),
      String() => types.contains('string'),
      List() => types.contains('array'),
      Map() => types.contains('object') && value.keys.every((k) => k is String),
      num() =>
        value.isFinite &&
            (types.contains('number') ||
                types.contains('integer') && value % 1 == 0),
      _ => false,
    };
    if (types.isNotEmpty && !matches) {
      yield '$path: wrong type.';
      return;
    }
    if (spec.containsKey('const') && !_same(spec['const'], value)) {
      yield '$path: constant mismatch.';
    }
    if (spec['enum'] case final List choices
        when !choices.any((v) => _same(v, value))) {
      yield '$path: unlisted value.';
    }
    for (final group in variants.entries) {
      final n = group.value.where((r) => r.errors(value, path).isEmpty).length;
      if (n == 0 || group.key == 'oneOf' && n != 1) {
        yield '$path: invalid ${group.key}.';
      }
    }
    if (value is Map) {
      for (final k in requiredKeys) {
        if (!value.containsKey(k)) yield '$path.$k: required.';
      }
      for (final k in value.keys) {
        final rule = properties[k];
        if (rule != null) {
          yield* rule.errors(value[k], '$path.$k');
        } else if (spec['additionalProperties'] == false) {
          yield '$path: unexpected property.';
        }
      }
    }
    if (value is List && element != null) {
      for (final (i, item) in value.indexed) {
        yield* element!.errors(item, '$path[$i]');
      }
    }
    final bounds = switch (value) {
      String() => ('minLength', 'maxLength', value.runes.length),
      List() => ('minItems', 'maxItems', value.length),
      num() => ('minimum', 'maximum', value),
      _ => null,
    };
    if (bounds != null) {
      final (min, max, n) = bounds;
      if (!n.isFinite ||
          n < ((spec[min] as num?) ?? double.negativeInfinity) ||
          n > ((spec[max] as num?) ?? double.infinity)) {
        yield '$path: outside limits.';
      }
    }
  }
}
