import 'package:dox_mysql_native/dox_mysql_native.dart';
import 'package:dox_postgres_native/dox_postgres_native.dart';

import 'db_driver.dart';
import 'mysql_native_driver.dart';
import 'postgres_native_driver.dart';
import 'replica_driver.dart';

/// The rows for models. It is for the ORM only, and no driver class has a
/// member for it, so a class that extends or implements a driver works as
/// before.
///
/// Only a driver and a pool of exactly the built-in classes give the
/// faster rows of the native drivers (`MysqlNativeRow`, `PgNativeRow`). A
/// subclass can override `query()` or `stream()` (eg. to change the sql),
/// and a pool of another class can not make such rows. Then, and for a
/// driver of the app, the rows come from [DBDriver.query] and
/// [DBDriver.stream].
///
/// The ORM reads such a row with `fromMap()` and keeps it in the model. It
/// makes a plain map of it when the app reads `originalMap`. All rows that
/// go to the app as maps come from [DBDriver.query] and [DBDriver.stream].
abstract final class ModelRows {
  /// true for a row of a class of a native driver. Only such a row is
  /// copied to a plain map before it goes to the app. A map of any other
  /// class (eg. of a driver of the app) goes to the app as it is.
  static bool isDriverRow(Map<String, dynamic> row) =>
      row is PgNativeRow || row is MysqlNativeRow;

  /// like [DBDriver.query] of [driver], for rows that become models
  static Future<List<Map<String, dynamic>>> query(
    DBDriver driver,
    String query, {
    String? primaryKey,
    Map<String, dynamic>? substitutionValues,
  }) {
    if (driver.runtimeType == ReplicaDriver) {
      driver = (driver as ReplicaDriver).driverFor(query);
    }
    Type type = driver.runtimeType;
    if (type == PostgresNativeDriver) {
      PostgresNativeDriver postgres = driver as PostgresNativeDriver;
      if (postgres.pool.runtimeType == PgNativePool) {
        return postgresModelRows(postgres, query, substitutionValues);
      }
    } else if (type == MysqlNativeDriver) {
      MysqlNativeDriver mysql = driver as MysqlNativeDriver;
      if (mysql.pool.runtimeType == MysqlNativePool) {
        return mysqlModelRows(mysql, query, primaryKey, substitutionValues);
      }
    }
    return driver.query(
      query,
      primaryKey: primaryKey,
      substitutionValues: substitutionValues,
    );
  }

  /// like [DBDriver.stream] of [driver], for rows that become models
  static Stream<List<Map<String, dynamic>>> stream(
    DBDriver driver,
    String query, {
    Map<String, dynamic>? substitutionValues,
    int chunkSize = 1000,
  }) {
    if (driver.runtimeType == ReplicaDriver) {
      driver = (driver as ReplicaDriver).driverFor(query);
    }
    Type type = driver.runtimeType;
    if (type == PostgresNativeDriver) {
      PostgresNativeDriver postgres = driver as PostgresNativeDriver;
      if (postgres.pool.runtimeType == PgNativePool) {
        return postgresModelStream(
          postgres,
          query,
          substitutionValues,
          chunkSize,
        );
      }
    } else if (type == MysqlNativeDriver) {
      MysqlNativeDriver mysql = driver as MysqlNativeDriver;
      if (mysql.pool.runtimeType == MysqlNativePool) {
        return mysqlModelStream(mysql, query, substitutionValues, chunkSize);
      }
    }
    return driver.stream(
      query,
      substitutionValues: substitutionValues,
      chunkSize: chunkSize,
    );
  }
}
