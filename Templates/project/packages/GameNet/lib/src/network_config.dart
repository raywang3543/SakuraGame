/// Shared client defaults. Build settings apply to every session in the app.
abstract final class GameNetConfig {
  static const signal = String.fromEnvironment('GAMENET_SIGNAL');
  static const stun = String.fromEnvironment('GAMENET_STUN');
  static const signalingTimeout = Duration(seconds: 15);
  static const reconnectGrace = Duration(seconds: 60);
  static const handshakeTimeout = Duration(seconds: 12);
  static const heartbeatInterval = Duration(seconds: 15);
  static const peerTimeout = Duration(seconds: 8);
  static const Duration? relayAfter =
      bool.fromEnvironment('ENABLE_RELAY', defaultValue: true)
      ? Duration(seconds: 2)
      : null;

  /// Resolve the deployment's signaling endpoint without using page parameters.
  static Uri signalingUri({Uri? base, String address = signal}) {
    final page = base ?? Uri.base;
    final web = page.scheme == 'http' || page.scheme == 'https';
    final value = address.trim();
    if (value.isEmpty && page.scheme == 'http') {
      return Uri(scheme: 'http', host: page.host, port: 8787, path: '/');
    }
    final uri = Uri.parse(value.isEmpty ? '/signal/' : value);
    if (!uri.hasScheme &&
        (!web || uri.hasAuthority || !uri.path.startsWith('/'))) {
      throw ArgumentError(
        'Set GAMENET_SIGNAL to an absolute HTTP(S) URL '
        'or a root-relative web path.',
      );
    }
    final endpoint = uri.hasScheme ? uri : page.resolveUri(uri);
    if ((endpoint.scheme != 'https' && endpoint.scheme != 'http') ||
        (page.scheme == 'https' && endpoint.scheme != 'https') ||
        endpoint.host.isEmpty ||
        endpoint.userInfo.isNotEmpty ||
        endpoint.hasQuery ||
        endpoint.hasFragment) {
      throw ArgumentError(
        'Invalid GAMENET_SIGNAL. Use HTTPS on secure pages '
        'and omit credentials, query and fragment.',
      );
    }
    return endpoint;
  }

  /// Local candidates only by default. Accept one STUN host with optional port.
  static List<Map<String, Object?>> iceServers([String address = stun]) {
    final value = address.trim();
    if (value.isEmpty) return const [];
    final match = RegExp(
      r'^stun:(?:[a-zA-Z0-9._-]+|\[([0-9a-fA-F:]+)\])(?::([0-9]{1,5}))?$',
    ).firstMatch(value);
    if (match == null) {
      throw ArgumentError('GAMENET_STUN must be a single stun:host[:port].');
    }
    if (match[1] case final ipv6?) Uri.parseIPv6Address(ipv6);
    final port = int.parse(match[2] ?? '3478');
    if (port < 1 || port > 65535) {
      throw ArgumentError('GAMENET_STUN port must be between 1 and 65535.');
    }
    return [
      {'urls': value},
    ];
  }
}
