import 'package:flutter/material.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/core/widgets/runner_avatar.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/club_item.dart';
import 'package:run_to_claim/data/models/club_leaderboard_response.dart';
import 'package:run_to_claim/data/services/clubs_service.dart';
import 'package:run_to_claim/data/services/friends_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';

class ClubsScreen extends StatefulWidget {
  const ClubsScreen({
    super.key,
    this.clubsService,
    this.friendsService,
    this.refreshSignal,
  });

  final ClubsService? clubsService;
  final FriendsService? friendsService;
  final Listenable? refreshSignal;

  @override
  State<ClubsScreen> createState() => _ClubsScreenState();
}

class _ClubsScreenState extends State<ClubsScreen> {
  late final ClubsService _clubs;
  List<ClubItem>? _items;
  String? _error;
  int? _joiningId;

  @override
  void initState() {
    super.initState();
    _clubs = widget.clubsService ?? ClubsService();
    widget.refreshSignal?.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_load);
    super.dispose();
  }

  int? get _myClubId {
    final fromProfile = SessionService.instance.user?.clubId;
    if (fromProfile != null) return fromProfile;
    for (final c in _items ?? const <ClubItem>[]) {
      if (c.isJoined) return c.id;
    }
    return null;
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final res =
          await _clubs.listClubs(userId: SessionService.instance.userId);
      if (mounted) setState(() => _items = res.clubs);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
  }

  Future<void> _join(ClubItem club) async {
    final switching = _myClubId != null && _myClubId != club.id;
    if (switching) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.darkSurface,
          title: Text(
            'Join ${club.name}?',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'You can only belong to one club. Your territories will count toward the new club.',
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
              child: const Text('Join', style: TextStyle(color: AppTheme.lime)),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _joiningId = club.id);
    try {
      final res = await _clubs.joinClub(club.id,
          userId: SessionService.instance.userId);
      if (!mounted) return;
      final moved = res.territoriesTransferred ?? 0;
      showAppSnackBar(
        context,
        [
          res.message.isNotEmpty ? res.message : 'Welcome to ${club.name}!',
          if (moved > 0) '$moved of your bases now fly its colors.',
        ].join(' '),
      );
      await SessionService.instance.refreshQuietly();
      await _load();
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyError(e), isError: true);
    } finally {
      if (mounted) setState(() => _joiningId = null);
    }
  }

  Future<void> _leave(ClubItem club) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.darkSurface,
        title: Text(
          'Leave ${club.name}?',
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'You\'ll run solo. Your bases stay yours but stop counting for the club.',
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
            child:
                const Text('Leave', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _joiningId = club.id);
    try {
      final res = await _clubs.leaveClub(club.id);
      if (!mounted) return;
      showAppSnackBar(
          context, res.message.isNotEmpty ? res.message : 'You left the club');
      await SessionService.instance.refreshQuietly();
      await _load();
    } catch (e) {
      if (mounted) showAppSnackBar(context, friendlyError(e), isError: true);
    } finally {
      if (mounted) setState(() => _joiningId = null);
    }
  }

  void _openLeaderboard(ClubItem club) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LeaderboardSheet(
        club: club,
        clubs: _clubs,
        friends: widget.friendsService ?? FriendsService(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBackground,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'Clubs',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_error != null && _items == null) {
      return ErrorStateView(message: _error!, onRetry: _load);
    }
    final items = _items;
    if (items == null) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.lime));
    }

    final myId = _myClubId;
    final sorted = [...items]..sort((a, b) {
        if (a.id == myId) return -1;
        if (b.id == myId) return 1;
        return b.territoryCount.compareTo(a.territoryCount);
      });

    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.lime,
      child: sorted.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 80),
                EmptyStateView(
                  icon: Icons.groups_outlined,
                  message: 'No clubs yet. Check back soon!',
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: sorted.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final club = sorted[i];
                return _ClubCard(
                  club: club,
                  isMine: club.id == myId,
                  joining: _joiningId == club.id,
                  onJoin: _joiningId == null ? () => _join(club) : null,
                  onLeave: _joiningId == null ? () => _leave(club) : null,
                  onLeaderboard: () => _openLeaderboard(club),
                );
              },
            ),
    );
  }
}

class _ClubCard extends StatelessWidget {
  const _ClubCard({
    required this.club,
    required this.isMine,
    required this.joining,
    required this.onJoin,
    required this.onLeave,
    required this.onLeaderboard,
  });

  final ClubItem club;
  final bool isMine;
  final bool joining;
  final VoidCallback? onJoin;
  final VoidCallback? onLeave;
  final VoidCallback onLeaderboard;

  @override
  Widget build(BuildContext context) {
    final color =
        AppTheme.fromHex(club.color, fallback: const Color(0xFFE91E63));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isMine ? color : Colors.white.withValues(alpha: 0.08),
          width: isMine ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RunnerAvatar(
                  url: club.avatarUrl,
                  name: club.name,
                  color: color,
                  radius: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      club.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${club.memberCount} members',
                      style: const TextStyle(
                          color: AppTheme.darkMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (isMine)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'MY CLUB',
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          if (club.tagline != null && club.tagline!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              club.tagline!,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (club.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              club.description,
              style: const TextStyle(
                  color: Color(0xFFB8C2D1), fontSize: 13, height: 1.35),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Chip(
                  icon: Icons.shield,
                  text: '${club.territoryCount} territories'),
              _Chip(
                  icon: Icons.route, text: '${RunFormat.km(club.totalKm)} km'),
              if (club.totalAreaKm2 != null && club.totalAreaKm2! > 0)
                _Chip(
                    icon: Icons.crop_square,
                    text: RunFormat.area(club.totalAreaKm2!)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onLeaderboard,
                  icon: const Icon(Icons.leaderboard_outlined, size: 18),
                  label: const Text('Leaderboard'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFF344054)),
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              if (!isMine) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onJoin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.lime,
                      foregroundColor: AppTheme.navy,
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: joining
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.navy,
                            ),
                          )
                        : const Text('Join'),
                  ),
                ),
              ] else ...[
                const SizedBox(width: 10),
                Expanded(
                  child: TextButton(
                    key: const Key('leave_club_button'),
                    onPressed: onLeave,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      minimumSize: const Size(0, 44),
                    ),
                    child: joining
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.redAccent,
                            ),
                          )
                        : const Text('Leave club'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.darkSurfaceAlt,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppTheme.cyan, size: 14),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }
}

class _LeaderboardSheet extends StatefulWidget {
  const _LeaderboardSheet({
    required this.club,
    required this.clubs,
    required this.friends,
  });

  final ClubItem club;
  final ClubsService clubs;
  final FriendsService friends;

  @override
  State<_LeaderboardSheet> createState() => _LeaderboardSheetState();
}

class _LeaderboardSheetState extends State<_LeaderboardSheet> {
  late Future<ClubLeaderboardResponse> _future;

  /// Runners we've just sent a request to, and ones with a request in flight.
  final Set<int> _requested = {};
  final Set<int> _sending = {};

  Future<void> _addFriend(int userId, String username) async {
    setState(() => _sending.add(userId));
    try {
      final res = await widget.friends.sendRequest(userId);
      if (!mounted) return;
      setState(() => _requested.add(userId));
      showAppSnackBar(
        context,
        res.friendshipStatus == 'friends'
            ? 'You and @$username are now friends'
            : 'Friend request sent to @$username',
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isConflict) setState(() => _requested.add(userId));
      showAppSnackBar(
        context,
        e.isRouteMissing ? 'Friends aren\'t available yet.' : e.userMessage,
        isError: !e.isConflict,
      );
    } finally {
      if (mounted) setState(() => _sending.remove(userId));
    }
  }

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<ClubLeaderboardResponse> _fetch() => widget.clubs.getClubLeaderboard(
        widget.club.id,
        currentUserId: SessionService.instance.userId,
      );

  @override
  Widget build(BuildContext context) {
    final myId = SessionService.instance.userId;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      maxChildSize: 0.92,
      minChildSize: 0.4,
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
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.club.name} Leaderboard',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<ClubLeaderboardResponse>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppTheme.lime),
                  );
                }
                if (snap.hasError) {
                  return ErrorStateView(
                    message: friendlyError(snap.error!),
                    onRetry: () => setState(() => _future = _fetch()),
                  );
                }
                final rows = snap.data!.leaderboard;
                if (rows.isEmpty) {
                  return const EmptyStateView(
                    icon: Icons.emoji_events_outlined,
                    message: 'No members have claimed territory yet.',
                  );
                }
                return ListView.builder(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: rows.length,
                  itemBuilder: (_, i) {
                    final m = rows[i];
                    final isMe =
                        myId != null ? m.userId == myId : m.isCurrentUser;
                    final medal = switch (m.rank) {
                      1 => AppTheme.gold,
                      2 => const Color(0xFFC0C0C0),
                      3 => const Color(0xFFCD7F32),
                      _ => null,
                    };
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isMe
                            ? AppTheme.neonCyan.withValues(alpha: 0.1)
                            : AppTheme.darkSurfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                        border:
                            isMe ? Border.all(color: AppTheme.neonCyan) : null,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 28,
                            child: Text(
                              '#${m.rank}',
                              style: TextStyle(
                                color: medal ?? AppTheme.darkMuted,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          RunnerAvatar(
                              url: m.avatarUrl,
                              name: m.username,
                              color: AppTheme.neonCyan,
                              radius: 16),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isMe ? '${m.username} (you)' : m.username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.shield,
                                      color: AppTheme.cyan, size: 13),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${m.territories}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                [
                                  '${RunFormat.km(m.totalKm)} km',
                                  if (m.avgPace != null) '${m.avgPace} /km',
                                ].join(' • '),
                                style: const TextStyle(
                                  color: AppTheme.darkMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          if (!isMe && int.tryParse(m.userId) != null)
                            _AddFriendButton(
                              key: Key('lb_add_${m.userId}'),
                              requested:
                                  _requested.contains(int.parse(m.userId)),
                              sending: _sending.contains(int.parse(m.userId)),
                              onPressed: () =>
                                  _addFriend(int.parse(m.userId), m.username),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AddFriendButton extends StatelessWidget {
  const _AddFriendButton({
    super.key,
    required this.requested,
    required this.sending,
    required this.onPressed,
  });

  final bool requested;
  final bool sending;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (sending) {
      return const Padding(
        padding: EdgeInsets.only(left: 12),
        child: SizedBox(
          width: 18,
          height: 18,
          child:
              CircularProgressIndicator(strokeWidth: 2, color: AppTheme.lime),
        ),
      );
    }
    return IconButton(
      tooltip: requested ? 'Request sent' : 'Add friend',
      onPressed: requested ? null : onPressed,
      icon: Icon(
        requested ? Icons.how_to_reg : Icons.person_add_alt_1,
        color: requested ? AppTheme.darkMuted : AppTheme.lime,
        size: 20,
      ),
    );
  }
}
