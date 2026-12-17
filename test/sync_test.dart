import 'dart:async';
import 'dart:io';

import 'package:fieldbook/visits/repository.dart';
import 'package:fieldbook/visits/sync.dart';
import 'package:fieldbook/visits/visit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late VisitRepository db;
  late DateTime now;
  late SyncService worker;

  Future<VisitRepository> open() => VisitRepository.open(
    factory: databaseFactoryFfiNoIsolate,
    path: '${dir.path}/journal.db',
  );
  Future<void> add(String name) =>
      db.add(name, Outcome.followUp, ' Call Friday ', now: now);
  Future<Visit> onlyVisit() async => (await db.today(now)).visits.single;
  Future<void> run(SendVisit send) {
    worker = SyncService(db, send, clock: () => now);
    return worker.configure(active: true, online: true);
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('fieldbook-test-');
    db = await open();
    now = DateTime(2026, 4, 1, 10);
  });
  tearDown(() async {
    worker.dispose();
    await db.close();
    await dir.delete(recursive: true);
  });

  test('ack keeps original UUID and trimmed content', () async {
    await add('  Fern Cafe ');
    final original = await onlyVisit();
    expect(original.synced, isFalse);
    final sent = <String>[];
    await run((visit) async => sent.add(visit.id));
    await worker.trigger();
    final row = await onlyVisit();
    expect(sent, [original.id]);
    expect(row.id, original.id);
    expect(row.synced, isTrue);
    expect(row.shop, 'Fern Cafe');
    expect(row.note, 'Call Friday');
    expect(row.outcome, Outcome.followUp);
    expect(await db.nextDue(), isNull);
  });

  test(
    'failure deadline survives reopen and same UUID succeeds when due',
    () async {
      await add('A');
      final sent = <String>[];
      Future<void> send(Visit v) async {
        sent.add(v.id);
        if (sent.length == 1) throw TimeoutException('timeout');
      }

      await run(send);
      worker.dispose();
      await db.close();
      db = await open();
      final failed = await onlyVisit();
      expect(failed.synced, isFalse);
      expect(failed.attempts, 1);
      expect(failed.retryAt, now.add(const Duration(seconds: 2)));
      await run(send);
      expect(sent, [failed.id]);
      now = failed.retryAt!;
      await worker.trigger();
      expect(sent, [failed.id, failed.id]);
      expect((await onlyVisit()).synced, isTrue);
      expect((await onlyVisit()).retryAt, isNull);
    },
  );

  test(
    'offline insert persists, local midnight hides it but sync recovers it',
    () async {
      var calls = 0;
      worker = SyncService(db, (v) async {
        calls++;
      }, clock: () => now);
      await worker.configure(online: false, active: true);
      now = DateTime(2026, 3, 31, 23, 59, 59);
      await add('Last night');
      await worker.trigger(force: true);
      expect(calls, 0);
      worker.dispose();
      await db.close();
      db = await open();
      expect((await onlyVisit()).shop, 'Last night');
      now = DateTime(2026, 4);
      await add('Midnight');
      expect((await onlyVisit()).shop, 'Midnight');
      expect((await db.today(now)).pending, 2);
      final order = <String>[];
      await run((v) async => order.add(v.shop));
      expect(order, ['Last night', 'Midnight']);
      expect((await db.today(now)).pending, 0);
    },
  );

  test(
    'concurrent triggers coalesce and pick up a mid-flight insert',
    () async {
      await add('A');
      final started = Completer<void>();
      final release = Completer<void>();
      final order = <String>[];
      final drain = run((v) async {
        order.add(v.shop);
        if (!started.isCompleted) started.complete();
        await release.future;
      });
      await started.future;
      await add('B');
      final other = worker.trigger();
      worker.trigger(force: true);
      expect(order, ['A']);
      release.complete();
      await Future.wait([drain, other]);
      expect(order, ['A', 'B']);
      expect((await db.today(now)).pending, 0);
    },
  );

  test(
    'one failing visit does not block another, backoff caps at a minute',
    () async {
      await add('A');
      now = now.add(const Duration(seconds: 1));
      await add('B');
      await run((v) async {
        if (v.shop == 'A') throw Exception();
      });
      expect((await db.today(now)).synced, 1);
      for (final seconds in [2, 4, 8, 16, 32, 60, 60]) {
        expect(await db.nextDue(), now.add(Duration(seconds: seconds)));
        now = (await db.nextDue())!;
        await worker.trigger();
      }
    },
  );

  test(
    'manual retry bypasses one deadline but cannot send while paused',
    () async {
      await add('A');
      final api = FakeEndpoint(db, latency: Duration.zero)..failNext = true;
      await run(api.send);
      expect((await onlyVisit()).attempts, 1);
      await worker.configure(online: true, active: false);
      await worker.trigger(force: true);
      expect((await onlyVisit()).synced, isFalse);
      await worker.configure(online: true, active: true);
      expect((await onlyVisit()).synced, isFalse);
      await worker.trigger(force: true);
      expect((await onlyVisit()).synced, isTrue);
    },
  );

  test(
    'connection loss in flight leaves the queued visit recoverable',
    () async {
      await add('A');
      final api = FakeEndpoint(db, latency: Duration.zero);
      await run((visit) {
        final request = api.send(visit);
        api.connected = false;
        return request;
      });
      expect((await onlyVisit()).synced, isFalse);
      expect((await onlyVisit()).attempts, 1);
    },
  );

  test(
    'a failed local ack leaves one durable receipt and a recoverable row',
    () async {
      await add('After acceptance');
      final raw = await databaseFactoryFfiNoIsolate.openDatabase(
        '${dir.path}/journal.db',
      );
      await raw.execute("""CREATE TRIGGER fail_ack BEFORE UPDATE ON visits
      BEGIN SELECT RAISE(ABORT, 'write failure'); END""");
      await run(FakeEndpoint(db, latency: Duration.zero).send);
      expect(worker.storageError, isTrue);
      expect((await onlyVisit()).synced, isFalse);
      expect((await onlyVisit()).attempts, 0);
      expect(await raw.query('fake_receipts'), hasLength(1));
      await raw.execute('DROP TRIGGER fail_ack');
      await worker.trigger();
      expect(worker.storageError, isFalse);
      expect((await onlyVisit()).synced, isTrue);
      expect(await raw.query('fake_receipts'), hasLength(1));
    },
  );

  test('replaying acceptance after a crash is idempotent', () async {
    await add('A');
    final id = (await onlyVisit()).id;
    await db.acceptReceipt(id);
    await db.close();
    db = await open();
    await run(FakeEndpoint(db, latency: Duration.zero).send);
    expect((await onlyVisit()).synced, isTrue);
    expect((await onlyVisit()).id, id);
  });
}
