import 'dart:async';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'visit.dart';

class VisitRepository {
  VisitRepository._(this._db);
  final Database _db;
  final _changes = StreamController<void>.broadcast();
  Stream<void> get changes => _changes.stream;

  static Future<VisitRepository> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final db = await (factory ?? databaseFactory).openDatabase(
      path ?? p.join(await getDatabasesPath(), 'fieldbook.db'),
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''CREATE TABLE visits (
          id TEXT PRIMARY KEY NOT NULL,
          shop_name TEXT NOT NULL,
          outcome TEXT NOT NULL,
          note TEXT NOT NULL DEFAULT '',
          created_at INTEGER NOT NULL,
          sync_status TEXT NOT NULL DEFAULT 'pending' CHECK(sync_status IN ('pending', 'synced')),
          attempt_count INTEGER NOT NULL DEFAULT 0,
          next_retry_at INTEGER,
          synced_at INTEGER,
          last_error TEXT
        )''');
          await db.execute('CREATE INDEX by_date ON visits(created_at, id)');
          await db.execute(
            'CREATE INDEX by_retry ON visits(sync_status, next_retry_at)',
          );
          await db.execute(
            'CREATE TABLE fake_receipts (id TEXT PRIMARY KEY NOT NULL)',
          );
        },
      ),
    );
    return VisitRepository._(db);
  }

  Future<void> add(
    String shop,
    Outcome outcome,
    String note, {
    DateTime? now,
  }) async {
    await _db.insert('visits', {
      'id': const Uuid().v4(),
      'shop_name': shop.trim(),
      'outcome': outcome.name,
      'note': note.trim(),
      'created_at': (now ?? DateTime.now()).millisecondsSinceEpoch,
    });
    _publish();
  }

  void _publish() {
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<Journal> today(DateTime time) => _db.transaction((txn) async {
    final local = time.toLocal();
    final start = DateTime(local.year, local.month, local.day);
    final end = DateTime(local.year, local.month, local.day + 1);
    final rows = await txn.query(
      'visits',
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'created_at DESC, id DESC',
    );
    final count = Sqflite.firstIntValue(
      await txn.rawQuery('SELECT COUNT(*) FROM visits WHERE sync_status = ?', [
        'pending',
      ]),
    )!;
    return Journal(start, rows.map(Visit.fromRow).toList(), count);
  });

  Future<List<Visit>> eligible(DateTime now, {bool force = false}) async {
    final rows = await _db.query(
      'visits',
      where:
          'sync_status = ? AND (? = 1 OR next_retry_at IS NULL OR next_retry_at <= ?)',
      whereArgs: ['pending', force ? 1 : 0, now.millisecondsSinceEpoch],
      orderBy: 'created_at, id',
    );
    return rows.map(Visit.fromRow).toList();
  }

  Future<DateTime?> nextDue() async {
    final due = Sqflite.firstIntValue(
      await _db.rawQuery(
        'SELECT MIN(COALESCE(next_retry_at, 0)) FROM visits WHERE sync_status = ?',
        ['pending'],
      ),
    );
    return due == null ? null : DateTime.fromMillisecondsSinceEpoch(due);
  }

  // Separate commits model a remote acceptance followed by a local ack.
  Future<void> acceptReceipt(String id) async {
    await _db.insert('fake_receipts', {
      'id': id,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> acknowledge(String id, DateTime now) => _update(id, {
    'sync_status': 'synced',
    'synced_at': now.millisecondsSinceEpoch,
    'next_retry_at': null,
    'attempt_count': 0,
    'last_error': null,
  });

  Future<void> defer(Visit visit, DateTime deadline, String reason) =>
      _update(visit.id, {
        'attempt_count': visit.attempts + 1,
        'next_retry_at': deadline.millisecondsSinceEpoch,
        'last_error': reason,
      });

  Future<void> _update(String id, Map<String, Object?> values) async {
    await _db.update(
      'visits',
      values,
      where: 'id = ? AND sync_status = ?',
      whereArgs: [id, 'pending'],
    );
    _publish();
  }

  Future<void> close() async {
    await _changes.close();
    await _db.close();
  }
}
