import 'dart:io';

import 'package:dox_orm/dox_orm.dart';

class DatabaseConfig {
  /// Name of the connection
  String connection;

  /// List of database connections
  Map<String, ConnectionConfig> connections;

  /// A database url, like `postgres://user:pass@host:5432/db`.
  /// See [ConnectionConfig.fromUrl] for the forms it reads.
  ///
  /// The rule: when it is set, it wins. It replaces the config of
  /// [connection] (the default connection). That config still gives
  /// `debug`, `printer`, `logRedact`, `slowQueryMs`, `extra`, and the
  /// read hosts with `sticky` (see [ConnectionConfig.read]): the url is
  /// the write host then. Other named connections do not change.
  ///
  /// When not given, it is the `DATABASE_URL` environment variable only,
  /// not the `.env` file. An app passes `url: env.databaseUrl`, so it
  /// also reads `.env`, the same as `dox migrate`.
  /// An empty text means no url.
  String? url;

  /// opt-in ORM behaviors, all off by default. See [OrmFlags].
  OrmFlags flags;

  /// warnings for N+1 queries and big results, off by default. See
  /// [OrmStrict].
  OrmStrict strict;

  /// the embedder of the `@Embed()` fields, null when there are none
  EmbedConfig? embed;

  DatabaseConfig({
    required this.connection,
    required this.connections,
    String? url,
    this.flags = const OrmFlags(),
    this.strict = const OrmStrict.off(),
    this.embed,
  }) : url = url ?? Platform.environment['DATABASE_URL'];

  ConnectionConfig? _fromUrl;

  /// get database connection configuration
  ConnectionConfig getConnectionConfig([String? connectionName]) {
    String name = connectionName ?? connection;
    String? databaseUrl = url?.trim();
    if (name == connection && databaseUrl != null && databaseUrl.isNotEmpty) {
      ConnectionConfig? base = connections[connection];
      return _fromUrl ??=
          ConnectionConfig.fromUrl(
              databaseUrl,
              debug: base?.debug ?? false,
              printer: base?.printer,
              logRedact: base?.logRedact ?? const <String>[],
              slowQueryMs: base?.slowQueryMs,
              extra: base?.extra ?? const <String, dynamic>{},
            )
            // the url is the write host: the read hosts stay
            ..read = base?.read
            ..sticky = base?.sticky ?? false;
    }
    ConnectionConfig? conn = connections[name];
    if (conn == null) {
      throw Exception('$name not found');
    }
    return conn;
  }
}
