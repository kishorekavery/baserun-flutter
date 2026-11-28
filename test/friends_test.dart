import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/friends_response.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/models/runner_summary.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/clubs_service.dart';
import 'package:run_to_claim/data/services/friends_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/data/services/users_service.dart';
import 'package:run_to_claim/features/clubs/clubs_screen.dart';
import 'package:run_to_claim/features/friends/friends_screen.dart';
import 'package:run_to_claim/features/profile/profile_screen.dart';

import 'helpers/fake_backend.dart';

/// In-memory implementation of the friends contract in friends_api.md,
/// from the point of view of runner 14 (the signed-in user).
class FakeFriendsServer {
  static const me = 14;
  final runners = <int, Map<String, dynamic>>{
    2: {
      'user_id': 2,
      'username': 'runvicky',
      'territory_color': '#E91E63',
      'total_km': 120.4,
      'bases_held': 9
    },
    3: {
      'user_id': 3,
      'username': 'priya_r',
      'territory_color': '#00B0FF',
      'club_name': 'Marina Striders'
    },
    4: {'user_id': 4, 'username': 'karthik', 'territory_color': '#FF9100'},
    5: {'user_id': 5, 'username': 'meena.run', 'territory_color': '#76FF03'},
  };
  final friends = <int>{2};
  // request id -> {from, to}
  final requests = <int, Map<String, int>>{
    10: {'from': 3, 'to': me},
    11: {'from': me, 'to': 4},
  };
  int _nextId = 100;

  String status(int id) {
    if (id == me) return 'self';
    if (friends.contains(id)) return 'friends';
    for (final r in requests.values) {
      if (r['from'] == me && r['to'] == id) return 'outgoing_pending';
      if (r['from'] == id && r['to'] == me) return 'incoming_pending';
    }
    return 'none';
  }

  int? requestWith(int id) {
    for (final e in requests.entries) {
      if ((e.value['from'] == me && e.value['to'] == id) ||
          (e.value['from'] == id && e.value['to'] == me)) {
        return e.key;
      }
    }
    return null;
  }

  Map<String, dynamic> summary(int id) => {
        ...runners[id]!,
        'friendship_status': status(id),
        'request_id': requestWith(id)
      };

  Map<String, dynamic> item(int reqId) {
    final r = requests[reqId]!;
    final incoming = r['to'] == me;
    return {
      'id': reqId,
      'direction': incoming ? 'incoming' : 'outgoing',
      'status': 'pending',
      'user': summary(incoming ? r['from']! : r['to']!),
      'created_at': '2026-10-24T08:00:00Z',
    };
  }

  void install(FakeBackend b) {
    b
      ..on(
          'GET /api/v1/friends',
          (_) => FakeBackend.json({
                'total': friends.length,
                'incoming_pending_count':
                    requests.values.where((r) => r['to'] == me).length,
                'friends': [
                  for (final id in friends)
                    {...summary(id), 'friends_since': '2026-10-20T10:00:00Z'},
                ],
              }))
      ..on(
          'GET /api/v1/friends/requests',
          (_) => FakeBackend.json({
                'incoming': [
                  for (final e in requests.entries)
                    if (e.value['to'] == me) item(e.key)
                ],
                'outgoing': [
                  for (final e in requests.entries)
                    if (e.value['from'] == me) item(e.key)
                ],
              }))
      ..on('GET /api/v1/users/search', (r) {
        final q = r.url.queryParameters['q']!.toLowerCase();
        return FakeBackend.json({
          'query': q,
          'results': [
            for (final id in runners.keys)
              if ((runners[id]!['username'] as String).contains(q)) summary(id),
          ],
        });
      })
      ..on('POST /api/v1/friends/requests', (r) {
        final to = (jsonDecode(r.body) as Map)['to_user_id'] as int;
        if (status(to) != 'none') {
          return FakeBackend.json(
              {'detail': 'Friend request already exists', 'code': 'CONFLICT'},
              409);
        }
        final id = _nextId++;
        requests[id] = {'from': me, 'to': to};
        return FakeBackend.json({
          'status': 'success',
          'message': 'Friend request sent',
          'friendship_status': 'outgoing_pending',
          'request_id': id,
        });
      })
      ..on('DELETE /api/v1/friends/2', (_) {
        friends.remove(2);
        return FakeBackend.json({
          'status': 'success',
          'message': 'Friend removed',
          'friendship_status': 'none'
        });
      });
    for (final id in [10, 11]) {
      b
        ..on('POST /api/v1/friends/requests/$id/accept', (_) {
          final r = requests.remove(id)!;
          friends.add(r['from']!);
          return FakeBackend.json({
            'status': 'success',
            'message': 'You are now friends',
            'friendship_status': 'friends'
          });
        })
        ..on('POST /api/v1/friends/requests/$id/decline', (_) {
          requests.remove(id);
          return FakeBackend.json({
            'status': 'success',
            'message': 'Request declined',
            'friendship_status': 'none'
          });
        })
        ..on('DELETE /api/v1/friends/requests/$id', (_) {
          requests.remove(id);
          return FakeBackend.json({
            'status': 'success',
            'message': 'Request withdrawn',
            'friendship_status': 'none'
          });
        });
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeBackend backend;
  late FakeFriendsServer server;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    backend = FakeBackend();
    server = FakeFriendsServer()..install(backend);
    ApiConfig.setTokenStore(InMemoryTokenStore('test_token'));
    SessionService.instance
      ..configure(
        auth: AuthService(client: backend.apiClient()),
        users: UsersService(client: backend.apiClient()),
      )
      ..setUser(FullUserProfileResponse.fromJson(FakeBackend.profile));
  });

  Widget app(Widget home) => MaterialApp(
        home: home,
        onGenerateRoute: (s) => MaterialPageRoute(
          settings: s,
          builder: (_) => s.name == '/friends'
              ? FriendsScreen(
                  friendsService: FriendsService(client: backend.apiClient()),
                  initialTab: (s.arguments as Map?)?['tab'] as int? ?? 0,
                )
              : Scaffold(body: Text('route:${s.name}')),
        ),
      );

  FriendsScreen screen({int tab = 0}) => FriendsScreen(
        friendsService: FriendsService(client: backend.apiClient()),
        initialTab: tab,
      );

  test('models parse the contract', () {
    final r = FriendsResponse.fromJson({
      'total': 1,
      'incoming_pending_count': 2,
      'friends': [server.summary(2)],
    });
    expect(r.friends.single.username, 'runvicky');
    expect(r.friends.single.friendshipStatus, RunnerSummary.friends);
    expect(r.incomingPendingCount, 2);
    expect(
        RunnerSummary.fromJson(
            const {'id': 7, 'username': 'x', 'first_name': 'Ana'}).displayName,
        'Ana');
  });

  testWidgets('shows "coming soon" until the backend ships the endpoints',
      (tester) async {
    final bare = FakeBackend(); // no friends routes → generic 404 "Not Found"
    await tester.pumpWidget(app(FriendsScreen(
        friendsService: FriendsService(client: bare.apiClient()))));
    await tester.pumpAndSettle();
    expect(find.textContaining('coming soon'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('server errors offer a retry instead', (tester) async {
    backend.on('GET /api/v1/friends',
        (_) => FakeBackend.json({'detail': 'boom'}, 500));
    await tester.pumpWidget(app(screen()));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('lists friends with the requests badge', (tester) async {
    await tester.pumpWidget(app(screen()));
    await tester.pumpAndSettle();
    expect(find.text('Friends (1)'), findsOneWidget);
    expect(find.byKey(const Key('friend_2')), findsOneWidget);
    expect(find.textContaining('Friends since Oct 20, 2026'), findsOneWidget);
    expect(find.byKey(const Key('requests_badge')), findsOneWidget);
    expect(
        backend
            .requestsTo('GET', '/api/v1/friends')
            .single
            .headers['Authorization'],
        'Bearer test_token');
  });

  testWidgets('accepting a request makes them a friend', (tester) async {
    await tester.pumpWidget(app(screen(tab: 1)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('incoming_10')), findsOneWidget);
    expect(find.byKey(const Key('outgoing_11')), findsOneWidget);

    await tester.tap(find.byKey(const Key('accept_10')));
    await tester.pumpAndSettle();

    expect(backend.requestsTo('POST', '/api/v1/friends/requests/10/accept'),
        hasLength(1));
    expect(find.byKey(const Key('incoming_10')), findsNothing);
    expect(find.text('Friends (2)'), findsOneWidget);
    expect(find.byKey(const Key('requests_badge')), findsNothing);
  });

  testWidgets('declining and withdrawing requests', (tester) async {
    await tester.pumpWidget(app(screen(tab: 1)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('decline_10')));
    await tester.pumpAndSettle();
    expect(backend.requestsTo('POST', '/api/v1/friends/requests/10/decline'),
        hasLength(1));

    await tester.tap(find.descendant(
        of: find.byKey(const Key('outgoing_11')),
        matching: find.text('Cancel')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Withdraw'));
    await tester.pumpAndSettle();
    expect(backend.requestsTo('DELETE', '/api/v1/friends/requests/11'),
        hasLength(1));
    expect(find.text('No pending requests.'), findsOneWidget);
  });

  testWidgets('search shows the right action per runner and sends requests',
      (tester) async {
    await tester.pumpWidget(app(screen(tab: 2)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('friend_search_field')), 'r');
    await tester.pump(const Duration(milliseconds: 500));
    expect(backend.requestsTo('GET', '/api/v1/users/search'), isEmpty,
        reason: 'needs 2+ letters');

    await tester.enterText(find.byKey(const Key('friend_search_field')), 'ri');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byKey(const Key('friend_search_field')), 'r');
    await tester.enterText(find.byKey(const Key('friend_search_field')), 'ru');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    // Debounced: only the settled query hit the server.
    expect(
        backend
            .requestsTo('GET', '/api/v1/users/search')
            .map((r) => r.url.queryParameters['q']),
        ['ru']);
    expect(find.byKey(const Key('add_friend_5')), findsOneWidget); // meena.run
    expect(
        find.descendant(
            of: find.byKey(const Key('result_2')),
            matching: find.text('Friends')),
        findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('friend_search_field')), 'karthik');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byKey(const Key('result_4')),
            matching: find.text('Requested')),
        findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('friend_search_field')), 'meena');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add_friend_5')));
    await tester.pumpAndSettle();
    expect(backend.lastBody('POST', '/api/v1/friends/requests'),
        {'to_user_id': 5});
    expect(
        find.descendant(
            of: find.byKey(const Key('result_5')),
            matching: find.text('Requested')),
        findsOneWidget);
  });

  testWidgets('removing a friend asks first', (tester) async {
    await tester.pumpWidget(app(screen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove friend'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(backend.requestsTo('DELETE', '/api/v1/friends/2'), hasLength(1));
    expect(find.textContaining('No friends yet'), findsOneWidget);
  });

  testWidgets('profile shows waiting requests and opens the Requests tab',
      (tester) async {
    await tester.pumpWidget(app(ProfileScreen(
      usersService: UsersService(client: backend.apiClient()),
      friendsService: FriendsService(client: backend.apiClient()),
    )));
    await tester.pumpAndSettle();
    final item = find.byKey(const Key('profile_friends_item'));
    await tester.scrollUntilVisible(item, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    expect(find.text('1 request waiting'), findsOneWidget);

    await tester.tap(item);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('incoming_10')), findsOneWidget);
  });

  testWidgets('add friend straight from a club leaderboard', (tester) async {
    await tester.pumpWidget(app(ClubsScreen(
      clubsService: ClubsService(client: backend.apiClient()),
      friendsService: FriendsService(client: backend.apiClient()),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Leaderboard').first);
    await tester.pumpAndSettle();
    server.friends.clear(); // runvicky (2) isn't a friend in this scenario

    expect(find.byKey(const Key('lb_add_14')), findsNothing); // that's me
    await tester.tap(find.byKey(const Key('lb_add_2')));
    await tester.pumpAndSettle();
    expect(backend.lastBody('POST', '/api/v1/friends/requests'),
        {'to_user_id': 2});
    expect(find.byTooltip('Request sent'), findsOneWidget);
  });

  testWidgets('friends screen fits a small phone with large text',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final tab in [0, 1, 2]) {
      await tester.pumpWidget(app(screen(tab: tab)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
