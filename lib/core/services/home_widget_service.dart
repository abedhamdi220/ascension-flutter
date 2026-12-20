import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum HomeWidgetAction { spend, recover }

class HomeWidgetActionEntry {
  const HomeWidgetActionEntry({required this.action, this.id});

  final HomeWidgetAction action;
  final String? id;
}

/// Lightweight MethodChannel bridge to Android's native
/// [AscensionFocusWidgetProvider]. Uses a persistent Claim/ACK queue on Android
/// so taps are never lost between engine init and Navigator readiness.
class HomeWidgetService {
  HomeWidgetService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName) {
    _channel.setMethodCallHandler(_handlePlatformCall);
  }

  static const String _channelName = 'com.example.game/home_widget';

  final MethodChannel _channel;
  final StreamController<HomeWidgetAction> _actionsController =
      StreamController<HomeWidgetAction>.broadcast();

  final ListQueue<HomeWidgetActionEntry> _pendingQueue =
      ListQueue<HomeWidgetActionEntry>();
  final Set<String> _knownIds = <String>{};
  // A late MethodChannel delivery can arrive after the same action was loaded
  // from the native snapshot and ACKed. Keep a bounded tombstone set so that
  // this delayed duplicate cannot be enqueued again in the current process.
  final LinkedHashSet<String> _acknowledgedIds = LinkedHashSet<String>();
  bool _disposed = false;

  Stream<HomeWidgetAction> get actions => _actionsController.stream;
  HomeWidgetAction? get pendingAction =>
      _pendingQueue.isEmpty ? null : _pendingQueue.first.action;

  HomeWidgetActionEntry? peekPendingEntry() =>
      _pendingQueue.isEmpty ? null : _pendingQueue.first;

  bool _enqueueUnique(HomeWidgetActionEntry entry, {bool atFront = false}) {
    final id = entry.id;
    if (id != null &&
        (_acknowledgedIds.contains(id) || !_knownIds.add(id))) {
      return false;
    }
    if (atFront) {
      _pendingQueue.addFirst(entry);
    } else {
      _pendingQueue.addLast(entry);
    }
    return true;
  }

  Future<void> _handlePlatformCall(MethodCall call) async {
    if (_disposed || call.method != 'onWidgetAction') return;
    final entry = _parseEntry(call.arguments);
    if (entry == null) return;
    if (_enqueueUnique(entry)) {
      _actionsController.add(entry.action);
    }
  }

  Future<HomeWidgetAction?> loadInitialAction() async {
    if (_disposed) return null;
    try {
      final rawList = await _channel.invokeMethod<List<Object?>>(
        'peekPendingActions',
      );
      if (rawList != null && !_disposed) {
        final entries = <HomeWidgetActionEntry>[];
        for (final item in rawList) {
          final parsed = _parseEntry(item);
          if (parsed != null) entries.add(parsed);
        }
        // Preserve native FIFO order ahead of any live tap received mid-call.
        for (final entry in entries.reversed) {
          _enqueueUnique(entry, atFront: true);
        }
      }
      return pendingAction;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> ackAction(HomeWidgetActionEntry entry) async {
    final id = entry.id;
    if (id != null) {
      // Do not release the in-memory claim until Android confirms that the
      // durable queue entry has been acknowledged.
      final acked = await _sendAck(id);
      if (!acked) return false;
      _knownIds.remove(id);
      _acknowledgedIds.add(id);
      // Bound process-lifetime deduplication memory while covering delayed
      // native callbacks and initial-queue snapshots. IDs are generated
      // uniquely by MainActivity, so an evicted ID cannot be a new action.
      if (_acknowledgedIds.length > 256) {
        _acknowledgedIds.remove(_acknowledgedIds.first);
      }
      _pendingQueue.removeWhere((pending) => pending.id == id);
      return true;
    }

    // Entries without IDs can only come from legacy payloads. Remove the
    // exact local entry; native durable entries always carry an ID.
    return _pendingQueue.remove(entry);
  }

  Future<bool> _sendAck(String id) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'ackWidgetAction',
        <String, Object>{'id': id},
      );
      // Native durable queue ACKs must be explicit. A null response is not
      // proof that the action was removed from SharedPreferences.
      return ok == true;
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
      return true;
    } on PlatformException catch (error) {
      debugPrint('HomeWidgetService.ackWidgetAction failed: $error');
      return false;
    }
  }

  HomeWidgetActionEntry? _parseEntry(Object? raw) {
    if (raw is Map) {
      final action = _parseAction(raw['action']);
      if (action == null) return null;
      final id = raw['id'] is String ? raw['id'] as String : null;
      return HomeWidgetActionEntry(action: action, id: id);
    }
    final action = _parseAction(raw);
    if (action == null) return null;
    return HomeWidgetActionEntry(action: action);
  }

  Future<void> updateSnapshot({
    required int attentionPercent,
    required String attentionZone,
    required String dailyRank,
  }) async {
    if (_disposed) return;
    try {
      await _channel.invokeMethod<void>('updateSnapshot', <String, Object>{
        'attentionPercent': attentionPercent.clamp(0, 100),
        'attentionZone': attentionZone,
        'dailyRank': dailyRank,
      });
    } on MissingPluginException {
      // Safe no-op outside Android runtime.
    } on PlatformException catch (error) {
      debugPrint('HomeWidgetService.updateSnapshot failed: $error');
    }
  }

  HomeWidgetAction? _parseAction(Object? raw) => switch (raw) {
    'spend' => HomeWidgetAction.spend,
    'recover' => HomeWidgetAction.recover,
    _ => null,
  };

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _channel.setMethodCallHandler(null);
    unawaited(_actionsController.close());
  }
}
