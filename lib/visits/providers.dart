import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'repository.dart';
import 'sync.dart';
import 'visit.dart';

final repositoryProvider = FutureProvider<VisitRepository>((ref) async {
  final opening = VisitRepository.open();
  ref.onDispose(
    () => unawaited(opening.then((db) => db.close(), onError: (_) {})),
  );
  return opening;
});

final todayProvider = FutureProvider<Journal>((ref) async {
  final db = ref.watch(repositoryProvider).requireValue;
  final changes = db.changes.listen((_) => ref.invalidateSelf());
  final now = DateTime.now();
  final midnight = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(midnight.difference(now), ref.invalidateSelf);
  ref.onDispose(() {
    changes.cancel();
    timer.cancel();
  });
  return db.today(now);
});

final endpointProvider = Provider(
  (ref) => FakeEndpoint(ref.watch(repositoryProvider).requireValue),
);
final offlineDemoProvider = StateProvider<bool>((ref) => false);

final activeProvider = StateProvider<bool>((ref) => true);

// Subscribe before checking so a late initial result cannot overwrite a newer event.
final transportProvider = StreamProvider<bool>((ref) {
  final connectivity = Connectivity();
  final controller = StreamController<bool>();
  var received = false;
  void report(List<ConnectivityResult> results) {
    if (controller.isClosed) return;
    received = true;
    controller.add(results.any((r) => r != ConnectivityResult.none));
  }

  void unavailable(Object error) {
    if (!controller.isClosed) controller.addError(error);
  }

  final sub = connectivity.onConnectivityChanged.listen(
    report,
    onError: unavailable,
  );
  connectivity.checkConnectivity().then((results) {
    if (!received) report(results);
  }, onError: unavailable);
  ref.onDispose(() {
    sub.cancel();
    controller.close();
  });
  return controller.stream;
});

final onlineProvider = Provider((ref) {
  final transport = ref.watch(transportProvider);
  return !ref.watch(offlineDemoProvider) &&
      !transport.isLoading &&
      transport.asData?.value == true;
});

final syncClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final syncProvider = ChangeNotifierProvider<SyncService>((ref) {
  final endpoint = ref.watch(endpointProvider);
  final service = SyncService(
    endpoint.repository,
    endpoint.send,
    clock: ref.watch(syncClockProvider),
  );
  void update() {
    endpoint.connected = ref.read(onlineProvider);
    service.configure(
      online: endpoint.connected,
      active: ref.read(activeProvider),
    );
  }

  ref.listen(onlineProvider, (_, _) => update());
  ref.listen(activeProvider, (_, _) => update());
  update();
  return service;
});
