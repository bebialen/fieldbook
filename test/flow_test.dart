import 'dart:async';

import 'package:fieldbook/main.dart';
import 'package:fieldbook/visits/providers.dart';
import 'package:fieldbook/visits/repository.dart';
import 'package:fieldbook/visits/visit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  testWidgets(
    'resume rechecks transport and drains earlier days without a new save',
    (tester) async {
      final db = await tester.runAsync(
        () => VisitRepository.open(
          factory: databaseFactoryFfiNoIsolate,
          path: inMemoryDatabasePath,
        ),
      );
      addTearDown(db!.close);
      tester.view.physicalSize = const Size(420, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await db.add('Yesterday', Outcome.followUp, '', now: DateTime(2001));
      var online = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWith((ref) async => db),
            transportProvider.overrideWith((ref) => Stream.value(online)),
          ],
          child: const Fieldbook(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your day starts here'), findsOneWidget);
      expect(find.textContaining('1 waiting across all days'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      online = true;
      await tester.pump(const Duration(seconds: 3));
      expect((await db.today(DateTime.now())).pending, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect((await db.today(DateTime.now())).pending, 0);
      expect(find.textContaining('waiting across all days'), findsNothing);
      expect(find.text('Yesterday'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'restore transport, fail once, then retry automatically with SQLite',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = await tester.runAsync(
        () => VisitRepository.open(
          factory: databaseFactoryFfiNoIsolate,
          path: inMemoryDatabasePath,
        ),
      );
      final transport = StreamController<bool>();
      addTearDown(transport.close);
      addTearDown(db!.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            repositoryProvider.overrideWith((ref) async => db),
            transportProvider.overrideWith((ref) => transport.stream),
            syncClockProvider.overrideWithValue(tester.binding.clock.now),
          ],
          child: const Fieldbook(),
        ),
      );
      transport.add(false);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Sync demo controls'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fail next request'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log a visit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Oak Grocer');
      await tester.tap(find.text(Outcome.successful.label));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save visit'));
      await tester.pumpAndSettle();
      expect(find.text('Pending'), findsOneWidget);
      final row = (await db.today(DateTime.now())).visits.single;
      Future<void> waitFor(String label) async {
        for (var frame = 0; frame < 35; frame++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (find.text(label).evaluate().isNotEmpty) return;
        }
        fail('Did not reach $label within 3.5 seconds of simulated time');
      }

      transport.add(true);
      await waitFor('Syncing');
      await waitFor('Retry pending');
      expect((await db.today(DateTime.now())).visits.single.attempts, 1);
      await waitFor('Syncing');
      await waitFor('Synced');
      final synced = (await db.today(DateTime.now())).visits.single;
      expect(synced.id, row.id);
      expect(synced.synced, isTrue);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
