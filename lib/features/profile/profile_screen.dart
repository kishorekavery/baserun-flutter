import 'dart:async';

import 'package:flutter/material.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/achievement_item.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/services/avatar_service.dart';
import 'package:run_to_claim/data/services/friends_service.dart';
import 'package:run_to_claim/features/profile/editable_avatar.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/data/services/users_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.usersService,
    this.friendsService,
    this.avatarService,
    this.refreshSignal,
  });

  final UsersService? usersService;
  final FriendsService? friendsService;
  final AvatarService? avatarService;
  final Listenable? refreshSignal;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final UsersService _users;
  late final FriendsService _friends;

  /// Incoming friend requests; null until known (or if friends are offline).
  int? _pendingRequests;
  int? _friendCount;
  final _session = SessionService.instance;

  static const _runsPageSize = 20;

  List<AchievementItem>? _achievements;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _users = widget.usersService ?? UsersService();
    _friends = widget.friendsService ?? FriendsService();
    _session.addListener(_onSessionChanged);
    widget.refreshSignal?.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionChanged);
    widget.refreshSignal?.removeListener(_load);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await _session.refreshProfile();
      unawaited(_loadFriendCounts());
      final achievements =
          await _users.getUserAchievements(profile.id.toString());
      if (mounted) setState(() => _achievements = achievements.achievements);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadFriendCounts() async {
    try {
      final res = await _friends.listFriends();
      if (!mounted) return;
      setState(() {
        _pendingRequests = res.incomingPendingCount;
        _friendCount = res.total;
      });
    } catch (_) {
      // Friends are optional; the menu entry still opens the screen.
    }
  }

  Future<void> _openFriends() async {
    await Navigator.pushNamed(
      context,
      '/friends',
      arguments: {'tab': (_pendingRequests ?? 0) > 0 ? 1 : 0},
    );
    if (mounted) unawaited(_loadFriendCounts());
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.darkSurface,
        title: const Text(
          'Log out?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'You\'ll need to sign in again to track runs.',
          style: TextStyle(color: Color(0xFFB8C2D1)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _session.signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  Future<void> _editIdentity() async {
    await Navigator.pushNamed(context, '/identity');
    if (mounted) await _load();
  }

  void _showSheet(
      {required String title,
      required Widget Function(ScrollController) body}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.92,
        minChildSize: 0.35,
        builder: (context, scroll) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Expanded(child: body(scroll)),
          ],
        ),
      ),
    );
  }

  void _showRuns(FullUserProfileResponse user) {
    _showSheet(
      title: 'My Runs',
      body: (scroll) => _AsyncList(
        pageSize: _runsPageSize,
        load: (offset) async => (await _users.getUserRuns(
          user.id.toString(),
          limit: _runsPageSize,
          offset: offset,
        ))
            .runs,
        empty: 'No recorded runs yet. Start your first run from the map!',
        emptyIcon: Icons.directions_run,
        controller: scroll,
        itemBuilder: (r) => _SheetTile(
          icon: r.isClaimed ? Icons.shield : Icons.directions_run,
          iconColor: r.isClaimed ? AppTheme.neonCyan : AppTheme.lime,
          title: r.title.isNotEmpty ? r.title : 'Run',
          trailing: r.badge,
          subtitle: [
            '${RunFormat.km(r.distanceKm)} km',
            if (r.duration.isNotEmpty) r.duration,
            if (r.pace.isNotEmpty) '${r.pace} /km',
            if (r.date.isNotEmpty) RunFormat.date(r.date),
          ].join(' • '),
        ),
      ),
    );
  }

  void _showTerritories(FullUserProfileResponse user) {
    _showSheet(
      title: 'My Territories',
      body: (scroll) => _AsyncList(
        load: (_) async =>
            (await _users.getUserTerritories(user.id.toString())).bases,
        empty:
            'You haven\'t claimed any territory yet. Close a loop on your next run!',
        emptyIcon: Icons.outlined_flag,
        controller: scroll,
        itemBuilder: (b) => _SheetTile(
          icon: Icons.shield,
          iconColor: AppTheme.fromHex(b.color ?? user.territoryColor),
          title: b.name?.isNotEmpty == true ? b.name! : 'Base #${b.id}',
          subtitle: [
            RunFormat.area(b.areaKm2),
            if (b.perimeterKm > 0)
              '${RunFormat.km(b.perimeterKm)} km perimeter',
            if (b.createdAt.isNotEmpty)
              RunFormat.date(b.createdAt.split(' ').first),
          ].join(' • '),
          onTap: () {
            Navigator.pop(context);
            Navigator.pushNamed(
              context,
              '/territory-detail',
              arguments: {'territoryId': b.id},
            );
          },
        ),
      ),
    );
  }

  void _showAchievements() {
    final items = _achievements ?? const <AchievementItem>[];
    _showSheet(
      title: 'Badges & Achievements',
      body: (scroll) => items.isEmpty
          ? const EmptyStateView(
              icon: Icons.emoji_events_outlined,
              message:
                  'No badges yet. Claim territory and log runs to unlock them!',
            )
          : ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                for (final a in items)
                  _SheetTile(
                    icon: _badgeIcon(a.badgeIcon),
                    iconColor: AppTheme.gold,
                    title: a.title,
                    subtitle: [
                      a.description,
                      if (a.unlockedAt.isNotEmpty)
                        'Unlocked ${RunFormat.date(a.unlockedAt.split(' ').first)}',
                    ].join(' • '),
                  ),
              ],
            ),
    );
  }

  static IconData _badgeIcon(String name) => switch (name.toLowerCase()) {
        'crown' => Icons.workspace_premium,
        'compass' => Icons.explore,
        'shield' => Icons.shield,
        'trophy' => Icons.emoji_events,
        'fire' || 'flame' => Icons.local_fire_department,
        'star' => Icons.star,
        'military_tech' || 'medal' => Icons.military_tech,
        'directions_run' || 'run' => Icons.directions_run,
        'bolt' => Icons.bolt,
        'groups' || 'club' => Icons.groups,
        _ => Icons.military_tech,
      };

  @override
  Widget build(BuildContext context) {
    final user = _session.user;

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBackground,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Profile',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        actions: [
          if (user != null)
            IconButton(
              tooltip: 'Edit identity',
              onPressed: _editIdentity,
              icon: const Icon(Icons.edit_outlined, color: Colors.white),
            ),
        ],
      ),
      body: user == null
          ? (_error != null
              ? ErrorStateView(message: _error!, onRetry: _load)
              : const Center(
                  child: CircularProgressIndicator(color: AppTheme.lime)))
          : RefreshIndicator(
              onRefresh: _load,
              color: AppTheme.lime,
              child: _buildContent(user),
            ),
    );
  }

  Widget _buildContent(FullUserProfileResponse user) {
    final color = AppTheme.fromHex(user.territoryColor);
    final fullName = [user.firstName, user.lastName ?? ''].join(' ').trim();
    final subtitle = [
      if (user.city.isNotEmpty) user.city,
      if (user.clubName != null && user.clubName!.isNotEmpty) user.clubName!,
    ].join(' • ');
    final badgeCount = _achievements?.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        const SizedBox(height: 10),
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 16)
              ],
            ),
            child: EditableProfileAvatar(
              user: user,
              avatarService: widget.avatarService,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          fullName.isNotEmpty ? fullName : user.username,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '@${user.username}',
          textAlign: TextAlign.center,
          style: TextStyle(
              color: color, fontSize: 13, fontWeight: FontWeight.w700),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.darkMuted, fontSize: 13),
          ),
        ],
        if (user.bio != null && user.bio!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            user.bio!.trim(),
            key: const Key('profile_bio'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Color(0xFFCFD6E0), fontSize: 13, height: 1.4),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.redAccent, fontSize: 12),
          ),
        ],
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: AppTheme.darkSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              Expanded(
                  child: _StatUnit(
                      value: '${user.totalTerritories}', label: 'Territories')),
              Container(width: 1, height: 36, color: Colors.white12),
              Expanded(
                  child: _StatUnit(
                      value: RunFormat.km(user.totalKm), label: 'Total KM')),
              Container(width: 1, height: 36, color: Colors.white12),
              Expanded(
                  child: _StatUnit(value: '${user.totalRuns}', label: 'Runs')),
            ],
          ),
        ),
        if (user.stats != null) ...[
          const SizedBox(height: 12),
          Container(
            key: const Key('profile_stats'),
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppTheme.darkSurface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _StatUnit(
                    value: user.stats!.avgPace ?? '–',
                    label: 'Avg Pace',
                    small: true,
                  ),
                ),
                Container(width: 1, height: 30, color: Colors.white12),
                Expanded(
                  child: _StatUnit(
                    value: user.stats!.totalDurationHours.toStringAsFixed(1),
                    label: 'Hours',
                    small: true,
                  ),
                ),
                Container(width: 1, height: 30, color: Colors.white12),
                Expanded(
                  child: _StatUnit(
                    value: '${user.stats!.basesClaimed}',
                    label: 'Ever Claimed',
                    small: true,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        _MenuItem(
          icon: Icons.outlined_flag,
          title: 'My Territories',
          subtitle: user.favoriteBase != null && user.favoriteBase!.isNotEmpty
              ? '${user.totalTerritories} held • favorite: ${user.favoriteBase}'
              : '${user.totalTerritories} held',
          onTap: () => _showTerritories(user),
        ),
        _MenuItem(
          icon: Icons.directions_run,
          title: 'My Runs',
          subtitle: '${user.totalRuns} recorded',
          onTap: () => _showRuns(user),
        ),
        _MenuItem(
          key: const Key('profile_friends_item'),
          icon: Icons.people_alt_outlined,
          title: 'Friends',
          subtitle: (_pendingRequests ?? 0) > 0
              ? '$_pendingRequests ${_pendingRequests == 1 ? 'request' : 'requests'} waiting'
              : _friendCount != null
                  ? '$_friendCount ${_friendCount == 1 ? 'friend' : 'friends'}'
                  : 'Find runners and add friends',
          badgeCount: _pendingRequests,
          onTap: _openFriends,
        ),
        _MenuItem(
          icon: Icons.emoji_events_outlined,
          title: 'Achievements',
          subtitle: badgeCount == null
              ? 'Loading…'
              : '$badgeCount ${badgeCount == 1 ? 'badge' : 'badges'} unlocked',
          onTap: _showAchievements,
        ),
        _MenuItem(
          icon: Icons.palette_outlined,
          title: 'Edit Profile',
          subtitle: 'Name, bio, handle and territory color',
          onTap: _editIdentity,
        ),
        const SizedBox(height: 14),
        TextButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout, color: Colors.redAccent, size: 18),
          label: const Text(
            'Log Out',
            style: TextStyle(
              color: Colors.redAccent,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Loads a list (optionally page by page) and renders loading / error /
/// empty / items states, with "Load more" while full pages keep coming.
class _AsyncList<T> extends StatefulWidget {
  const _AsyncList({
    required this.load,
    required this.itemBuilder,
    required this.empty,
    required this.emptyIcon,
    required this.controller,
    this.pageSize,
  });

  final Future<List<T>> Function(int offset) load;
  final Widget Function(T item) itemBuilder;
  final String empty;
  final IconData emptyIcon;
  final ScrollController controller;

  /// When set, the list is paginated with this page size.
  final int? pageSize;

  @override
  State<_AsyncList<T>> createState() => _AsyncListState<T>();
}

class _AsyncListState<T> extends State<_AsyncList<T>> {
  final List<T> _items = [];
  bool _loading = true;
  bool _hasMore = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.load(_items.length);
      if (!mounted) return;
      setState(() {
        _items.addAll(page);
        _hasMore = widget.pageSize != null && page.length >= widget.pageSize!;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      if (_loading) {
        return const Center(
            child: CircularProgressIndicator(color: AppTheme.lime));
      }
      if (_error != null) {
        return ErrorStateView(message: friendlyError(_error!), onRetry: _fetch);
      }
      return EmptyStateView(icon: widget.emptyIcon, message: widget.empty);
    }
    return ListView(
      controller: widget.controller,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        for (final item in _items) widget.itemBuilder(item),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              friendlyError(_error!),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent, fontSize: 12),
            ),
          ),
        if (_hasMore || _error != null)
          Center(
            child: _loading
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(color: AppTheme.lime),
                  )
                : TextButton(
                    onPressed: _fetch,
                    child: const Text('Load more',
                        style: TextStyle(color: AppTheme.lime)),
                  ),
          ),
      ],
    );
  }
}

class _SheetTile extends StatelessWidget {
  const _SheetTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  /// Small tag shown on the right, e.g. "Claimed Base".
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppTheme.darkSurfaceAlt,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(icon, color: iconColor, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                              color: AppTheme.darkMuted, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null && trailing!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      trailing!,
                      style: TextStyle(
                        color: iconColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                if (onTap != null)
                  const Icon(Icons.chevron_right,
                      color: AppTheme.darkMuted, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatUnit extends StatelessWidget {
  const _StatUnit(
      {required this.value, required this.label, this.small = false});

  final String value;
  final String label;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: small ? 17 : 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppTheme.darkMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badgeCount,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int? badgeCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppTheme.darkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppTheme.darkSurfaceAlt,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppTheme.cyan, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: const TextStyle(
                            color: AppTheme.darkMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if ((badgeCount ?? 0) > 0)
                  Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.danger,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badgeCount! > 99 ? '99+' : '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                const Icon(Icons.chevron_right,
                    color: AppTheme.darkMuted, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
