import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'repository.dart';
import 'visit.dart';

typedef SendVisit = Future<void> Function(Visit visit);

class FakeEndpoint {
  FakeEndpoint(
    this.repository, {
    this.latency = const Duration(milliseconds: 950),
  });
  final VisitRepository repository;
  final Duration latency;
  bool failNext = false;
  bool connected = true;

  Future<void> send(Visit visit) async {
    final fail = failNext;
    failNext = false;
    await Future<void>.delayed(latency);
    if (!connected) throw Exception('Connection lost');
    if (fail) throw Exception('Simulated failure');
    await repository.acceptReceipt(visit.id);
  }
}

class SyncService extends ChangeNotifier {
  SyncService(this.repository, this.send, {this.clock = DateTime.now});

  final VisitRepository repository;
  final SendVisit send;
  final DateTime Function() clock;

  bool _active = true;
  bool _online = false;
  bool _disposed = false;
  bool _rerun = false;
  bool _force = false;
  bool storageError = false;
  String? activeId;
  Future<void>? _flight;
  Timer? _timer;

  bool get _enabled => !_disposed && _active && _online;

  Future<void> configure({required bool online, required bool active}) {
    _active = active;
    _online = online;
    _timer?.cancel();
    return trigger();
  }

  Future<void> trigger({bool force = false}) {
    if (!_enabled) return Future.value();
    _rerun = true;
    _force |= force;
    return _flight ??= _drain();
  }

  Future<void> _drain() async {
    _timer?.cancel();
    try {
      while (_enabled && _rerun) {
        _rerun = false;
        final force = _force;
        _force = false;
        final batch = await repository.eligible(clock(), force: force);
        for (final visit in batch) {
          if (!_enabled) break;
          activeId = visit.id;
          notifyListeners();
          try {
            await send(visit).timeout(const Duration(seconds: 10));
          } catch (error) {
            final seconds = min(60, 2 << min(visit.attempts, 5));
            await repository.defer(
              visit,
              clock().add(Duration(seconds: seconds)),
              error is TimeoutException ? 'timeout' : 'transient',
            );
            continue;
          }
          // A failed local ack must not be classified as an endpoint failure.
          await repository.acknowledge(visit.id, clock());
        }
        if (!_enabled) break;
        final due = await repository.nextDue();
        storageError = false;
        if (due != null && !_rerun) _schedule(due.difference(clock()));
      }
    } catch (_) {
      // Storage unavailable. Keep the original pending row and avoid hot retries.
      storageError = true;
      _schedule(const Duration(seconds: 10));
    } finally {
      activeId = null;
      _flight = null;
      if (!_disposed) notifyListeners();
    }
  }

  void _schedule(Duration delay) {
    if (!_enabled) return;
    _timer?.cancel();
    _timer = Timer(delay.isNegative ? Duration.zero : delay, trigger);
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
