import 'dart:io';

/// User configured HTTP proxy settings.
///
/// [port] must be in the range 1-65535 and [host] must be non-empty for the
/// configuration to be usable. [username] and [password] are optional.
class ProxyConfig {
  static const int defaultPort = 7890;

  final bool enabled;
  final String host;
  final int port;
  final String username;
  final String password;

  const ProxyConfig({
    this.enabled = false,
    this.host = '',
    this.port = defaultPort,
    this.username = '',
    this.password = '',
  });

  bool get isValid => host.trim().isNotEmpty && port >= 1 && port <= 65535;

  /// Address formatted for the `PROXY host:port` syntax accepted by
  /// [HttpClient.findProxy]. IPv6 literals need brackets there.
  String get address {
    final value = host.trim();
    if (value.contains(':') && !value.startsWith('[')) {
      return '[$value]:$port';
    }
    return '$value:$port';
  }
}

/// Holds the proxy configuration currently applied to new HTTP connections.
///
/// The installed [ProxyHttpOverrides] reads this value when each connection
/// chooses its proxy, so saving new settings takes effect for new connections
/// without restarting the app.
class ProxySettings {
  ProxySettings._();

  static ProxyConfig _current = const ProxyConfig();

  static ProxyConfig get current => _current;

  static void update(ProxyConfig config) {
    _current = config;
  }
}

/// Routes all `dart:io` [HttpClient] instances through [ProxySettings].
///
/// Dio, package:http, flutter_cache_manager and cached_network_image all
/// create `dart:io` HttpClients internally, so installing this override in
/// `main()` covers the app's network stack including image downloads.
class ProxyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.findProxy = _findProxy;
    client.authenticateProxy = (host, port, scheme, realm) async {
      final config = ProxySettings.current;
      if (!config.enabled || !config.isValid || config.username.isEmpty) {
        return false;
      }
      if (host != _bareHost(config.host) || port != config.port) {
        return false;
      }
      client.addProxyCredentials(
        host,
        port,
        realm ?? '',
        HttpClientBasicCredentials(config.username, config.password),
      );
      return true;
    };
    return client;
  }

  static String _findProxy(Uri uri) {
    final config = ProxySettings.current;
    if (!config.enabled || !config.isValid) {
      return 'DIRECT';
    }
    return 'PROXY ${config.address}';
  }

  static String _bareHost(String host) {
    final value = host.trim();
    if (value.startsWith('[') && value.endsWith(']')) {
      return value.substring(1, value.length - 1);
    }
    return value;
  }
}
