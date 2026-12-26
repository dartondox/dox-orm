import 'package:dox_orm/dox_orm.dart';
import 'package:test/test.dart';

import 'connection.dart';

void main() {
  ConnectionConfig base = databaseConfig.getConnectionConfig();

  test('postgres and mysql use the native driver', () async {
    DBDriver driver = base.createDriver();
    addTearDown(driver.close);
    expect(driver, switch (base.driver) {
      Driver.postgres => isA<PostgresNativeDriver>(),
      Driver.mysql => isA<MysqlNativeDriver>(),
      Driver.sqlite => isNot(isA<PostgresNativeDriver>()),
    });
  });

  test('named connections use the same driver', () {
    SqlQueryBuilder.initializeWithDatabaseConfig(databaseConfig);
    DBDriver named = SqlQueryBuilder().getDBDriver(databaseConfig.connection);
    expect(named.runtimeType, SqlQueryBuilder().dbDriver.runtimeType);
  });

  test('a system where the drivers can not run stops with a clear error', () {
    String? Function(Driver) real = NativeDrivers.loadError;
    NativeDrivers.loadError = (Driver d) => 'no sockets (test)';
    addTearDown(() => NativeDrivers.loadError = real);

    for (Driver driver in <Driver>[Driver.postgres, Driver.mysql]) {
      ConnectionConfig config = ConnectionConfig(
        driver: driver,
        database: 'app',
        debug: false,
      );
      expect(
        config.createDriver,
        throwsA(
          isA<UnsupportedError>().having(
            (UnsupportedError e) => e.message,
            'message',
            allOf(
              contains('dox_${driver.name}_native) can not run on'),
              contains('no sockets (test)'),
              contains('Linux, macOS and Windows'),
              contains('Fix:'),
              isNot(contains('Rust')),
              isNot(contains('lib_path')),
            ),
          ),
        ),
      );
    }

    /// sqlite does not use the sockets of dox_io
    NativeDrivers.ensureAvailable(Driver.sqlite);
  });

  test('the drivers can run on this system', () {
    for (Driver driver in Driver.values) {
      NativeDrivers.ensureAvailable(driver);
    }
  });
}
