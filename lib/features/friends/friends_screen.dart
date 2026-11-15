import 'dart:async';

import 'package:flutter/material.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/core/widgets/runner_avatar.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/friend_action_response.dart';
import 'package:run_to_claim/data/models/friend_request_item.dart';
import 'package:run_to_claim/data/models/friend_requests_response.dart';
import 'package:run_to_claim/data/models/friends_response.dart';
import 'package:run_to_claim/data/models/runner_summary.dart';
import 'package:run_to_claim/data/services/friends_service.dart';

/// Friends list, pending requests (received / sent) and runner search.
class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key, this.friendsService, this.initialTab = 0});

  final FriendsService? friendsService;

  /// 0 = Friends, 1 = Requests, 2 = Find.
  final int initialTab;

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  late final FriendsService _service;

  FriendsResponse? _friends;
  FriendRequestsResponse? _requests;
  String? _error;
  bool _unavailable = false;

  /// Ids (request or user) with an action in flight, to disable their buttons.
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _service = widget.friendsService ?? FriendsService();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final results = await Future.wait([
        _service.listFriends(),
        _service.listRequests(),
      ]);
      if (!mounted) return;
      setState(() {
        _friends = results[0] as FriendsResponse;
        _requests = results[1] as FriendRequestsResponse;
        _unavailable = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _unavailable = e.isRouteMissing;
        _error = e.isRouteMissing ? null : e.userMessage;
      });
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
  }

  /// Runs a friend action, shows its message, and reloads both lists.
  Future<void> _run(
      String busyKey, Future<FriendActionResponse> Function() action,
      {String? success}) async {
    setState(() => _busy.add(busyKey));
    try {
      final res = await action();
      if (!mounted) return;
      showAppSnackBar(
        context,
        res.message.isNotEmpty ? res.message : (success ?? 'Done'),
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        e.isRouteMissing ? 'Friends aren\'t available yet.' : e.userMessage,
        isError: true,
      );
      // A 409 means the state changed elsewhere (e.g. they accepted first).
      if (e.isConflict) await _load();
    } finally {
      if (mounted) setState(() => _busy.remove(busyKey));
    }
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.darkSurface,
        title: Text(title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800)),
        content: Text(body, style: const TextStyle(color: Color(0xFFB8C2D1))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                Text(action, style: const TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  void _send(RunnerSummary r) =>
      _run('u${r.userId}', () => _service.sendRequest(r.userId),
          success: 'Friend request sent to @${r.username}');

  void _accept(int requestId) =>
      _run('r$requestId', () => _service.acceptRequest(requestId),
          success: 'You\'re now friends');

  void _decline(int requestId) =>
      _run('r$requestId', () => _service.declineRequest(requestId),
          success: 'Request declined');

  Future<void> _cancel(int requestId, String username) async {
    if (!await _confirm('Cancel request?',
        'Withdraw your friend request to @$username?', 'Withdraw')) {
      return;
    }
    await _run('r$requestId', () => _service.cancelRequest(requestId),
        success: 'Request withdrawn');
  }

  Future<void> _remove(RunnerSummary r) async {
    if (!await _confirm('Remove friend?',
        'Remove @${r.username} from your friends?', 'Remove')) {
      return;
    }
    await _run('u${r.userId}', () => _service.removeFriend(r.userId),
        success: 'Friend removed');
  }

  @override
  Widget build(BuildContext context) {
    final incoming = _requests?.incoming.length ?? 0;
    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab,
      child: Scaffold(
        backgroundColor: AppTheme.darkBackground,
        appBar: AppBar(
          backgroundColor: AppTheme.darkBackground,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          title: const Text(
            'Friends',
            style: TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
          ),
          bottom: TabBar(
            indicatorColor: AppTheme.lime,
            labelColor: Colors.white,
            unselectedLabelColor: AppTheme.darkMuted,
            labelStyle: const TextStyle(fontWeight: FontWeight.w800),
            tabs: [
              Tab(
                  text: _friends == null
                      ? 'Friends'
                      : 'Friends (${_friends!.total})'),
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Flexible(
                      child: Text(
                        'Requests',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (incoming > 0) ...[
                      const SizedBox(width: 6),
                      _CountBadge(count: incoming),
                    ],
                  ],
                ),
              ),
              const Tab(text: 'Find'),
            ],
          ),
        ),
        body: _unavailable
            ? const ErrorStateView(
                icon: Icons.group_add_outlined,
                message:
                    'Friends are coming soon. Check back after the next update!',
              )
            : TabBarView(
                children: [
                  _buildFriendsTab(),
                  _buildRequestsTab(),
                  _FindTab(
                    service: _service,
                    busy: _busy,
                    onSend: _send,
                    onAccept: _accept,
                    onCancel: _cancel,
                    refreshToken: _friends,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _loadingOrError(Widget Function() child) {
    if (_error != null && (_friends == null || _requests == null)) {
      return ErrorStateView(message: _error!, onRetry: _load);
    }
    if (_friends == null || _requests == null) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.lime));
    }
    return RefreshIndicator(
        onRefresh: _load, color: AppTheme.lime, child: child());
  }

  Widget _buildFriendsTab() => _loadingOrError(() {
        final friends = _friends!.friends;
        if (friends.isEmpty) {
          return ListView(children: const [
            SizedBox(height: 60),
            EmptyStateView(
              icon: Icons.people_outline,
              message:
                  'No friends yet. Use Find to look up runners by username.',
            ),
          ]);
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: friends.length,
          itemBuilder: (_, i) {
            final f = friends[i];
            return _RunnerTile(
              key: Key('friend_${f.userId}'),
              runner: f,
              subtitleExtra: f.friendsSince != null
                  ? 'Friends since ${RunFormat.date(f.friendsSince!)}'
                  : null,
              trailing: PopupMenuButton<String>(
                tooltip: 'More',
                icon: const Icon(Icons.more_vert, color: AppTheme.darkMuted),
                color: AppTheme.darkSurfaceAlt,
                onSelected: (_) => _remove(f),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'remove',
                    child: Text('Remove friend',
                        style: TextStyle(color: Colors.redAccent)),
                  ),
                ],
              ),
            );
          },
        );
      });

  Widget _buildRequestsTab() => _loadingOrError(() {
        final incoming = _requests!.incoming;
        final outgoing = _requests!.outgoing;
        if (incoming.isEmpty && outgoing.isEmpty) {
          return ListView(children: const [
            SizedBox(height: 60),
            EmptyStateView(
                icon: Icons.mark_email_read_outlined,
                message: 'No pending requests.'),
          ]);
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            if (incoming.isNotEmpty) ...[
              const _SectionLabel('RECEIVED'),
              for (final r in incoming) _incomingTile(r),
            ],
            if (outgoing.isNotEmpty) ...[
              const SizedBox(height: 8),
              const _SectionLabel('SENT'),
              for (final r in outgoing)
                _RunnerTile(
                  key: Key('outgoing_${r.id}'),
                  runner: r.user,
                  subtitleExtra: 'Sent ${RunFormat.date(r.createdAt)}',
                  trailing: TextButton(
                    onPressed: _busy.contains('r${r.id}')
                        ? null
                        : () => _cancel(r.id, r.user.username),
                    child: const Text('Cancel',
                        style: TextStyle(color: AppTheme.darkMuted)),
                  ),
                ),
            ],
          ],
        );
      });

  Widget _incomingTile(FriendRequestItem r) {
    final busy = _busy.contains('r${r.id}');
    return _RunnerTile(
      key: Key('incoming_${r.id}'),
      runner: r.user,
      subtitleExtra: 'Wants to be friends',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('decline_${r.id}'),
            tooltip: 'Decline',
            onPressed: busy ? null : () => _decline(r.id),
            icon: const Icon(Icons.close, color: AppTheme.darkMuted),
          ),
          const SizedBox(width: 4),
          ElevatedButton(
            key: Key('accept_${r.id}'),
            onPressed: busy ? null : () => _accept(r.id),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.lime,
              foregroundColor: AppTheme.navy,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Accept'),
          ),
        ],
      ),
    );
  }
}

/// Debounced username search with a per-result action.
class _FindTab extends StatefulWidget {
  const _FindTab({
    required this.service,
    required this.busy,
    required this.onSend,
    required this.onAccept,
    required this.onCancel,
    required this.refreshToken,
  });

  final FriendsService service;
  final Set<String> busy;
  final void Function(RunnerSummary) onSend;
  final void Function(int requestId) onAccept;
  final Future<void> Function(int requestId, String username) onCancel;

  /// Changes whenever the parent reloads, so results re-query their status.
  final Object? refreshToken;

  @override
  State<_FindTab> createState() => _FindTabState();
}

class _FindTabState extends State<_FindTab> with AutomaticKeepAliveClientMixin {
  static const minQuery = 2;

  final _controller = TextEditingController();
  Timer? _debounce;
  List<RunnerSummary>? _results;
  String? _error;
  bool _searching = false;
  int _seq = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void didUpdateWidget(covariant _FindTab old) {
    super.didUpdateWidget(old);
    if (!identical(old.refreshToken, widget.refreshToken) && _results != null) {
      _search(_controller.text);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < minQuery) {
      setState(() {
        _results = null;
        _error = null;
        _searching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(value));
  }

  Future<void> _search(String value) async {
    final q = value.trim();
    if (q.length < minQuery) return;
    final seq = ++_seq;
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      final res = await widget.service.searchRunners(q);
      if (!mounted || seq != _seq) return;
      setState(() => _results = res.results);
    } catch (e) {
      if (mounted && seq == _seq) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted && seq == _seq) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final results = _results;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            key: const Key('friend_search_field'),
            controller: _controller,
            onChanged: _onChanged,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.search,
            onSubmitted: _search,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppTheme.darkSurface,
              hintText: 'Search runners by username',
              hintStyle: const TextStyle(color: AppTheme.darkMuted),
              prefixIcon: const Icon(Icons.search, color: AppTheme.darkMuted),
              suffixIcon: _searching
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppTheme.lime),
                      ),
                    )
                  : null,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppTheme.neonCyan),
              ),
            ),
          ),
        ),
        Expanded(
          child: _error != null
              ? ErrorStateView(
                  message: _error!, onRetry: () => _search(_controller.text))
              : results == null
                  ? const EmptyStateView(
                      icon: Icons.person_search_outlined,
                      message: 'Type at least 2 letters of a username.',
                    )
                  : results.isEmpty
                      ? const EmptyStateView(
                          icon: Icons.search_off, message: 'No runners found.')
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: results.length,
                          itemBuilder: (_, i) => _RunnerTile(
                            key: Key('result_${results[i].userId}'),
                            runner: results[i],
                            trailing: _actionFor(results[i]),
                          ),
                        ),
        ),
      ],
    );
  }

  Widget? _actionFor(RunnerSummary r) {
    final busy = widget.busy.contains('u${r.userId}') ||
        (r.requestId != null && widget.busy.contains('r${r.requestId}'));
    switch (r.friendshipStatus) {
      case RunnerSummary.self:
        return const Text('You', style: TextStyle(color: AppTheme.darkMuted));
      case RunnerSummary.friends:
        return const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, color: AppTheme.neonLime, size: 18),
            SizedBox(width: 4),
            Text('Friends',
                style: TextStyle(
                    color: AppTheme.neonLime, fontWeight: FontWeight.w700)),
          ],
        );
      case RunnerSummary.outgoingPending:
        return TextButton(
          onPressed: busy || r.requestId == null
              ? null
              : () => widget.onCancel(r.requestId!, r.username),
          child: const Text('Requested',
              style: TextStyle(color: AppTheme.darkMuted)),
        );
      case RunnerSummary.incomingPending:
        return ElevatedButton(
          onPressed: busy || r.requestId == null
              ? null
              : () => widget.onAccept(r.requestId!),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.lime,
            foregroundColor: AppTheme.navy,
            minimumSize: const Size(0, 36),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Accept'),
        );
      default:
        return IconButton(
          key: Key('add_friend_${r.userId}'),
          tooltip: 'Add friend',
          onPressed: busy ? null : () => widget.onSend(r),
          icon: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: AppTheme.lime),
                )
              : const Icon(Icons.person_add_alt_1, color: AppTheme.lime),
        );
    }
  }
}

class _RunnerTile extends StatelessWidget {
  const _RunnerTile(
      {super.key, required this.runner, this.trailing, this.subtitleExtra});

  final RunnerSummary runner;
  final Widget? trailing;
  final String? subtitleExtra;

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.fromHex(runner.territoryColor);
    final details = [
      '@${runner.username}',
      if (runner.clubName != null && runner.clubName!.isNotEmpty)
        runner.clubName!,
      if (runner.totalKm != null) '${RunFormat.km(runner.totalKm!)} km',
      if (runner.basesHeld != null) '${runner.basesHeld} bases',
    ].join(' • ');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          RunnerAvatar(
            url: runner.avatarUrl,
            name: runner.displayName,
            color: color,
            radius: 20,
            ring: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  runner.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  details,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      const TextStyle(color: AppTheme.darkMuted, fontSize: 12),
                ),
                if (subtitleExtra != null)
                  Text(
                    subtitleExtra!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppTheme.cyan, fontSize: 11),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(
          text,
          style: const TextStyle(
            color: AppTheme.darkMuted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      );
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('requests_badge'),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: AppTheme.danger,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          count > 99 ? '99+' : '$count',
          style: const TextStyle(
              color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
        ),
      );
}
