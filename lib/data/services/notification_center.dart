import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/services/notifications_service.dart';

/// App-wide unread-notification count for badges.
///
/// Polls a lightweight count endpoint while the app is in the foreground and
/// a runner is signed in; pauses in the background and refreshes on resume.
/// If the backend doesn't have notifications yet it stops polling.
class NotificationCenter extends ChangeNotifier with WidgetsBindingObserver {
  NotificationCenter._();
  static final NotificationCenter instance = NotificationCenter._();

  static const pollInterval = Duration(seconds: 60);

  NotificationsService _service = NotificationsService();
  Timer? _timer;
  bool _active = false;
  bool _observing = false;

  int _unread = 0;
  int get unread => _unread;

  /// False once the backend reports the feature doesn't exist.
  bool _available = true;
  bool get available => _available;

  @visibleForTesting
  void configure({NotificationsService? service}) {
    if (service != null) _service = service;
    _available = true;
  }

  /// Call after sign-in (or when a signed-in shell appears).
  void start() {
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }
    _active = true;
    _schedule();
    refresh();
  }

  /// Call on sign-out.
  void stop() {
    _active = false;
    _timer?.cancel();
    _timer = null;
    _setUnread(0);
  }

  Future<void> refresh() async {
    if (!_available) return;
    try {
      _setUnread(await _service.unreadCount());
    } on ApiException catch (e) {
      if (e.isRouteMissing) {
        _available = false;
        _timer?.cancel();
        notifyListeners();
      }
    } catch (_) {
      // Transient; try again next tick.
    }
  }

  /// Optimistic local updates from the notifications screen.
  void markedRead(int count) => _setUnread((_unread - count).clamp(0, 1 << 30));
  void setUnread(int value) => _setUnread(value);

  void _setUnread(int value) {
    if (value == _unread) return;
    _unread = value;
    notifyListeners();
  }

  void _schedule() {
    _timer?.cancel();
    if (!_active || !_available) return;
    _timer = Timer.periodic(pollInterval, (_) => refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_active) return;
    if (state == AppLifecycleState.resumed) {
      _schedule();
      refresh();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }
}
