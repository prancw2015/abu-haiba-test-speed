import 'package:sqflite/sqflite.dart';

import '../../domain/models/speed_test_result.dart';
import '../services/database_service.dart';

class HistoryRepository {
  HistoryRepository({required DatabaseService databaseService})
      : _dbService = databaseService;

  final DatabaseService _dbService;

  Future<void> saveResult(SpeedTestResult result) async {
    final db = await _dbService.database;
    await db.insert(
      'speed_tests',
      result.toSqlRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<SpeedTestResult>> getAllResults({int limit = 200}) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'speed_tests',
      orderBy: 'timestamp_ms DESC',
      limit: limit,
    );
    return rows.map(SpeedTestResult.fromSqlRow).toList();
  }

  Future<void> markSynced(String id) async {
    final db = await _dbService.database;
    await db.update(
      'speed_tests',
      {'synced_to_cloud': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteResult(String id) async {
    final db = await _dbService.database;
    await db.delete(
      'speed_tests',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAll() async {
    final db = await _dbService.database;
    await db.delete('speed_tests');
  }
}
