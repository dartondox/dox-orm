import 'dart:io';

import 'package:dox_mysql_native/dox_mysql_native.dart';
import 'package:dox_orm/dox_orm.dart';
import 'package:dox_postgres_native/dox_postgres_native.dart';

/// Checks that the Postgres or MySQL driver can run on this operating
/// system. The drivers are Dart, and they use the sockets of `dox_io`.
/// These sockets work on Linux, macOS and Windows. Dox has no other
/// driver for these databases, so it stops with a clear error on other
/// systems.
class NativeDrivers {
  /// Why [driver] can not run on this operating system, or null when it
  /// can. Tests set it to act like a system with no sockets.
  static String? Function(Driver driver) loadError = _loadError;

  /// Throws an [UnsupportedError] when [driver] can not run on this
  /// operating system. The text gives the cause and the systems that
  /// work. SQLite does not use these sockets, so it never throws for it.
  static void ensureAvailable(Driver driver) {
    if (driver == Driver.sqlite) return;
    String? error = loadError(driver);
    if (error == null) return;
    String database = driver == Driver.postgres ? 'Postgres' : 'MySQL';
    throw UnsupportedError(
      'The $database driver (dox_${driver.name}_native) can not run on '
      'this operating system (${Platform.operatingSystem}): $error.\n'
      'The driver works on Linux, macOS and Windows. Fix: run the app on '
      'one of these systems, or use SQLite (`Driver.sqlite`) here.',
    );
  }

  static String? _loadError(Driver driver) => switch (driver) {
    Driver.postgres => PgNativePool.loadError,
    Driver.mysql => MysqlNativePool.loadError,
    Driver.sqlite => null,
  };
}
