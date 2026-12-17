import 'dart:async';

import 'package:fieldbook/main.dart';
import 'package:fieldbook/visits/providers.dart';
import 'package:fieldbook/visits/repository.dart';
import 'package:fieldbook/visits/visit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class ScreenRepository implements VisitRepository {
  final events = StreamController<void>.broadcast();
  final rows = <Visit>[];
  bool fail = false;
  Completer<void>? commit;
  int writes = 0;

  @override
  Stream<void> get changes => events.stream;
  @override
  Future<Journal> today(DateTime time) async =>
      Journal(time, List.of(rows), rows.length);

  @override
  Future<void> add(
    String shop,
    Outcome outcome,
    String note, {
    DateTime? now,
  }) async {
    writes++;
    if (fail) throw StateError('storage unavailable');
    await commit?.future;
    rows.add(
      Visit(
        id: '$writes',
        shop: shop.trim(),
        outcome: outcome,
        note: note,
        createdAt: now ?? DateTime.now(),
      ),
    );
    events.add(null);
  }

  // The widget tests stay offline. Unexpected sync work should fail the test.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<ScreenRepository> launch(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final db = ScreenRepository();
  addTearDown(db.events.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        repositoryProvider.overrideWith((ref) async => db),
        transportProvider.overrideWith((ref) => Stream.value(false)),
      ],
      child: const Fieldbook(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

void main() {
  testWidgets('sync menu labels stay aligned when toggled or reset', (
    tester,
  ) async {
    await launch(tester, size: const Size(360, 800));
    Future<void> openMenu(int checked) async {
      await tester.tap(find.byTooltip('Sync demo controls'));
      await tester.pumpAndSettle();
      final start = tester.getTopLeft(find.text('Sync demo')).dx;
      for (final label in [
        'Fail next request',
        'Simulate offline',
        'Restore normal',
      ]) {
        expect(tester.getTopLeft(find.text(label)).dx, start);
      }
      expect(find.byIcon(Icons.check_box_rounded), findsNWidgets(checked));
    }

    await openMenu(0);
    await tester.tap(find.text('Fail next request'));
    await tester.pumpAndSettle();
    await openMenu(1);
    await tester.tap(find.text('Simulate offline'));
    await tester.pumpAndSettle();
    await openMenu(2);
    await tester.tap(find.text('Restore normal'));
    await tester.pumpAndSettle();
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    await openMenu(0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('bottom actions clear system navigation and accept edge taps', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 44);
    tester.view.viewPadding = const FakeViewPadding(top: 32, bottom: 44);
    final db = await launch(tester, size: const Size(360, 800));
    await db.add('Market', Outcome.successful, '');
    await db.add('Cafe', Outcome.followUp, '');
    await tester.pumpAndSettle();

    Rect button(String label) => tester.getRect(
      find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      ),
    );
    final log = button('Log a visit');
    expect(log.bottom, 800 - 44 - 16);
    expect(log.height, greaterThanOrEqualTo(60));
    expect(log.width, 320);
    // Hit the lower edge away from the label twice before the route animates.
    await tester.tapAt(log.bottomCenter - const Offset(90, 3));
    await tester.tapAt(log.bottomCenter - const Offset(90, 3));
    await tester.pumpAndSettle();
    expect(button('Save visit').bottom, lessThanOrEqualTo(800 - 44 - 16));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Visit log'), findsOneWidget);
    tester.view.padding = const FakeViewPadding(bottom: 20);
    tester.view.viewPadding = const FakeViewPadding(bottom: 20);
    await tester.pumpAndSettle();
    expect(button('Log a visit').bottom, 800 - 20 - 16);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'validation, local error, duplicate tap and commit before return',
    (tester) async {
      final db = await launch(tester);
      expect(find.text('Your day starts here'), findsOneWidget);
      expect(find.textContaining("You're offline"), findsOneWidget);
      await tester.tap(find.text('Log a visit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '   ');
      await tester.tap(find.text('Save visit'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a shop name.'), findsOneWidget);
      expect(find.text('Choose an outcome.'), findsOneWidget);
      expect(db.writes, 0);
      await tester.enterText(find.byType(TextFormField).first, 'Fern Cafe');
      await tester.tap(find.text('Follow-up'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNWidgets(2));
      await tester.enterText(find.byType(TextFormField).last, 'Return Monday');
      db.fail = true;
      await tester.tap(find.text('Save visit'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Couldn’t save'), findsOneWidget);
      expect(find.text('Fern Cafe'), findsOneWidget);
      db.fail = false;
      db.commit = Completer<void>();
      await tester.tap(find.text('Save visit'));
      await tester.tap(find.text('Save visit'));
      await tester.pump();
      expect(db.writes, 2);
      expect(find.text('Saving…'), findsOneWidget);
      expect(find.text('Visit saved on this device.'), findsNothing);
      db.commit!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Fern Cafe'), findsOneWidget);
      expect(find.text('Return Monday'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(db.rows.single.outcome, Outcome.followUp);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'narrow screen, large type and keyboard keep actions accessible',
    (tester) async {
      final db = await launch(tester, size: const Size(320, 640), scale: 1.6);
      await db.add(
        'LongName' * 12,
        Outcome.notInterested,
        'A long note. ' * 40,
      );
      await tester.pumpAndSettle();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -640));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log a visit'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(find.text('Save visit').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
