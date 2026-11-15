import 'package:flutter/material.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/core/widgets/runner_avatar.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/app_notification.dart';
import 'package:run_to_claim/data/services/notification_center.dart';
import 'package:run_to_claim/data/services/notifications_service.dart';

/// Activity feed: friend requests, territory alerts, badges.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.service});

  final NotificationsService? service;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsService _service =
      widget.service ?? NotificationsService();
  final _center = NotificationCenter.instance;

  final List<AppNotification> _items = [];
  String? _cursor;
  bool _loading = true;
  bool _loadingMore = false;
  bool _unavailable = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items.isEmpty;
      _error = null;
    });
    try {
      final res = await _service.list();
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(res.notifications);
        _cursor = res.nextCursor;
      });
      _center.setUnread(res.unreadCount);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _unavailable = e.isRouteMissing;
        _error = e.isRouteMissing ? null : e.userMessage;
      });
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    final cursor = _cursor;
    if (cursor == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final res = await _service.list(cursor: cursor);
      if (!mounted) return;
      setState(() {
        _items.addAll(res.notifications);
        _cursor = res.nextCursor;
      });
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyError(e), isError: true);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _replace(AppNotification n) {
    final i = _items.indexWhere((x) => x.id == n.id);
    if (i >= 0) setState(() => _items[i] = n);
  }

  Future<void> _open(AppNotification n) async {
    if (!n.read) {
      _replace(n.copyWith(read: true));
      _center.markedRead(1);
      // Fire-and-forget: a failed read receipt isn't worth bothering the runner.
      _service.markRead(n.id).catchError((Object _) {});
    }
    final route = _routeFor(n);
    if (route == null || !mounted) return;
    await Navigator.pushNamed(context, route.$1, arguments: route.$2);
    if (mounted) _center.refresh();
  }

  static (String, Object?)? _routeFor(AppNotification n) => switch (n.type) {
        AppNotification.friendRequest => ('/friends', {'tab': 1}),
        AppNotification.friendAccepted => ('/friends', {'tab': 0}),
        AppNotification.territoryChallenged ||
        AppNotification.territoryLost ||
        AppNotification.territoryDefended =>
          n.territoryId == null
              ? null
              : ('/territory-detail', {'territoryId': n.territoryId}),
        _ => null,
      };

  Future<void> _markAllRead() async {
    final unread = _items.where((n) => !n.read).length;
    setState(() {
      for (var i = 0; i < _items.length; i++) {
        _items[i] = _items[i].copyWith(read: true);
      }
    });
    _center.setUnread(0);
    try {
      await _service.markAllRead();
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, friendlyError(e), isError: true);
      _center.setUnread(unread);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = _items.any((n) => !n.read);
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBackground,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Notifications',
          style: TextStyle(
              color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
        ),
        actions: [
          if (hasUnread)
            TextButton(
              key: const Key('mark_all_read'),
              onPressed: _markAllRead,
              child: const Text('Mark all read',
                  style: TextStyle(color: AppTheme.lime)),
            ),
        ],
      ),
      body: _unavailable
          ? const ErrorStateView(
              icon: Icons.notifications_none,
              message:
                  'Notifications are coming soon. Check back after the next update!',
            )
          : _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppTheme.lime))
              : _error != null && _items.isEmpty
                  ? ErrorStateView(message: _error!, onRetry: _load)
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppTheme.lime,
                      child: _items.isEmpty ? _empty() : _list(),
                    ),
    );
  }

  Widget _empty() => ListView(children: const [
        SizedBox(height: 80),
        EmptyStateView(
          icon: Icons.notifications_none,
          message:
              'You\'re all caught up. Friend requests and territory alerts show up here.',
        ),
      ]);

  Widget _list() {
    final now = DateTime.now();
    final rows = <Widget>[];
    String? section;
    for (final n in _items) {
      final s = _sectionFor(n.createdAt, now);
      if (s != section) {
        section = s;
        rows.add(_SectionHeader(s));
      }
      rows.add(_NotificationTile(
          key: Key('notification_${n.id}'), n: n, onTap: () => _open(n)));
    }
    if (_cursor != null) {
      rows.add(Center(
        child: _loadingMore
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(color: AppTheme.lime),
              )
            : TextButton(
                onPressed: _loadMore,
                child: const Text('Load more',
                    style: TextStyle(color: AppTheme.lime)),
              ),
      ));
    }
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: rows);
  }

  static String _sectionFor(String createdAt, DateTime now) {
    final t = DateTime.tryParse(createdAt)?.toLocal();
    if (t == null) return 'Earlier';
    final today = DateTime(now.year, now.month, now.day);
    if (!t.isBefore(today)) return 'Today';
    if (today.difference(DateTime(t.year, t.month, t.day)).inDays < 7) {
      return 'This week';
    }
    return 'Earlier';
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        child: Text(
          text.toUpperCase(),
          style: const TextStyle(
            color: AppTheme.darkMuted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      );
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({super.key, required this.n, required this.onTap});

  final AppNotification n;
  final VoidCallback onTap;

  static (IconData, Color) _style(String type) => switch (type) {
        AppNotification.friendRequest => (
            Icons.person_add_alt_1,
            AppTheme.neonCyan
          ),
        AppNotification.friendAccepted => (Icons.how_to_reg, AppTheme.neonLime),
        AppNotification.territoryChallenged => (Icons.flag, AppTheme.gold),
        AppNotification.territoryLost => (
            Icons.local_fire_department,
            AppTheme.danger
          ),
        AppNotification.territoryDefended => (Icons.shield, AppTheme.neonLime),
        AppNotification.badgeEarned => (Icons.military_tech, AppTheme.gold),
        AppNotification.clubJoined => (Icons.groups, AppTheme.neonCyan),
        _ => (Icons.notifications, AppTheme.darkMuted),
      };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _style(n.type);
    final actor = n.actor;
    final leading = actor != null
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              RunnerAvatar(
                url: actor.avatarUrl,
                name: actor.displayName,
                color: AppTheme.fromHex(actor.territoryColor),
                radius: 22,
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border:
                        Border.all(color: AppTheme.darkBackground, width: 2),
                  ),
                  child: Icon(icon, size: 11, color: AppTheme.navy),
                ),
              ),
            ],
          )
        : CircleAvatar(
            radius: 22,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, color: color, size: 22),
          );

    return Material(
      color: n.read
          ? Colors.transparent
          : AppTheme.neonCyan.withValues(alpha: 0.06),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              leading,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.title,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: n.read ? FontWeight.w600 : FontWeight.w800,
                      ),
                    ),
                    if (n.body.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        n.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFFB8C2D1),
                            fontSize: 13,
                            height: 1.3),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      RunFormat.timeAgo(n.createdAt),
                      style: const TextStyle(
                          color: AppTheme.darkMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (!n.read)
                Container(
                  key: Key('unread_dot_${n.id}'),
                  width: 9,
                  height: 9,
                  margin: const EdgeInsets.only(top: 6, left: 8),
                  decoration: const BoxDecoration(
                      color: AppTheme.neonCyan, shape: BoxShape.circle),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
