import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  DatabaseService({
    this._factory,
    this._customPath,
  });

  final DatabaseFactory? _factory;
  final String? _customPath;
  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final factory = _factory ?? databaseFactory;
    final path = _customPath ??
        p.join(await getDatabasesPath(), 'netpulse_history.db');

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE speed_tests (
              id TEXT PRIMARY KEY,
              timestamp_ms INTEGER NOT NULL,
              mode TEXT NOT NULL,
              isp_name TEXT NOT NULL,
              connection_type TEXT NOT NULL,
              download_mbps REAL NOT NULL,
              upload_mbps REAL NOT NULL,
              idle_ping_ms REAL NOT NULL,
              is_scheduled INTEGER NOT NULL DEFAULT 0,
              synced_to_cloud INTEGER NOT NULL DEFAULT 0,
              payload_json TEXT NOT NULL
            )
          ''');
          await db.execute(
            'CREATE INDEX idx_speed_tests_ts ON speed_tests(timestamp_ms DESC)',
          );
          await db.execute(
            'CREATE INDEX idx_speed_tests_isp ON speed_tests(isp_name)',
          );
        },
      ),
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
