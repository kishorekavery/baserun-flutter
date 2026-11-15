import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:run_to_claim/core/utils/geo.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/app_notification.dart';
import 'package:run_to_claim/data/services/notification_center.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/notifications_service.dart';
import 'package:run_to_claim/data/services/territories_service.dart';
import 'package:run_to_claim/features/home/home_map_screen.dart';
import 'package:run_to_claim/features/notifications/notifications_screen.dart';

import 'helpers/fake_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeBackend backend;
  late List<Map<String, dynamic>> feed;
  final now = DateTime.now().toUtc();
  String ago(Duration d) => now.subtract(d).toIso8601String();

  setUp(() {
    ApiConfig.setTokenStore(InMemoryTokenStore('test_token'));
    backend = FakeBackend();
    feed = [
      {
        'id': 1,
        'type': 'friend_request',
        'title': 'priya_r wants to be friends',
        'body': 'Tap to accept or decline.',
        'created_at': ago(const Duration(minutes: 5)),
        'read': false,
        'data': {'request_id': 10},
        'actor': {
          'user_id': 3,
          'username': 'priya_r',
          'first_name': 'Priya',
          'territory_color': '#00B0FF'
        },
      },
      {
        'id': 2,
        'type': 'territory_lost',
        'title': 'You lost Marina Circuit Alpha',
        'body': '@runvicky ran it 12s/km faster.',
        'created_at': ago(const Duration(days: 3)),
        'read': false,
        'data': {'territory_id': 42},
      },
      {
        'id': 3,
        'type': 'badge_earned',
        'title': 'New badge: 10K Club',
        'body': 'Ran over 10 km in a single session.',
        'created_at': ago(const Duration(days: 20)),
        'read': true,
        'data': {},
      },
    ];
    backend
      ..on('GET /api/v1/notifications', (r) {
        final cursor = r.url.queryParameters['cursor'];
        if (cursor == 'page2') {
          return FakeBackend.json({
            'unread_count': 2,
            'next_cursor': null,
            'notifications': [
              {
                'id': 4,
                'type': 'system',
                'title': 'Season 2 starts Monday',
                'body': '',
                'created_at': ago(const Duration(days: 40)),
                'read': true,
              },
            ],
          });
        }
        return FakeBackend.json({
          'unread_count': feed.where((n) => n['read'] == false).length,
          'next_cursor': 'page2',
          'notifications': feed,
        });
      })
      ..on(
          'GET /api/v1/notifications/unread-count',
          (_) => FakeBackend.json(
              {'unread_count': feed.where((n) => n['read'] == false).length}))
      ..on('POST /api/v1/notifications/read-all', (_) {
        for (final n in feed) {
          n['read'] = true;
        }
        return FakeBackend.json({'status': 'success', 'updated': 2});
      });
    for (final id in [1, 2, 3]) {
      backend.on('POST /api/v1/notifications/$id/read', (_) {
        feed.firstWhere((n) => n['id'] == id)['read'] = true;
        return FakeBackend.json({'status': 'success'});
      });
    }
    NotificationCenter.instance
      ..configure(service: NotificationsService(client: backend.apiClient()))
      ..setUnread(0);
  });

  tearDown(() => NotificationCenter.instance.stop());

  Widget app({List<RouteSettings>? opened}) => MaterialApp(
        home: NotificationsScreen(
            service: NotificationsService(client: backend.apiClient())),
        onGenerateRoute: (s) {
          opened?.add(s);
          return MaterialPageRoute(
              builder: (_) => Scaffold(body: Text('route:${s.name}')));
        },
      );

  test('timeAgo is compact like social feeds', () {
    final t = DateTime.utc(2026, 10, 24, 12);
    expect(
        RunFormat.timeAgo(t.toIso8601String(),
            now: t.add(const Duration(seconds: 20))),
        'now');
    expect(
        RunFormat.timeAgo(t.toIso8601String(),
            now: t.add(const Duration(minutes: 5))),
        '5m');
    expect(
        RunFormat.timeAgo(t.toIso8601String(),
            now: t.add(const Duration(hours: 3))),
        '3h');
    expect(
        RunFormat.timeAgo(t.toIso8601String(),
            now: t.add(const Duration(days: 2))),
        '2d');
    expect(
        RunFormat.timeAgo(t.toIso8601String(),
            now: t.add(const Duration(days: 30))),
        'Oct 24, 2026');
  });

  test('unknown types and missing data parse safely', () {
    final n = AppNotification.fromJson(
        const {'id': 9, 'type': 'shiny_new_thing', 'title': 'Hi'});
    expect(n.type, 'shiny_new_thing');
    expect(n.read, isFalse);
    expect(n.territoryId, isNull);
    expect(
        AppNotification.fromJson(
            const {'id': 1, 'read_at': '2026-10-24T00:00:00Z'}).read,
        isTrue);
  });

  testWidgets('groups by recency and marks unread', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('THIS WEEK'), findsOneWidget);
    expect(find.text('EARLIER'), findsOneWidget);
    expect(find.byKey(const Key('unread_dot_1')), findsOneWidget);
    expect(find.byKey(const Key('unread_dot_3')), findsNothing);
    expect(find.text('P'), findsOneWidget); // actor initials
    expect(find.text('5m'), findsOneWidget);
    expect(NotificationCenter.instance.unread, 2);
  });

  testWidgets('tapping opens the right screen and marks it read',
      (tester) async {
    final opened = <RouteSettings>[];
    await tester.pumpWidget(app(opened: opened));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('notification_1')));
    await tester.pumpAndSettle();
    expect(opened.last.name, '/friends');
    expect(opened.last.arguments, {'tab': 1});
    expect(backend.requestsTo('POST', '/api/v1/notifications/1/read'),
        hasLength(1));

    Navigator.of(tester.element(find.text('route:/friends'))).pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('unread_dot_1')), findsNothing);

    await tester.tap(find.byKey(const Key('notification_2')));
    await tester.pumpAndSettle();
    expect(opened.last.name, '/territory-detail');
    expect(opened.last.arguments, {'territoryId': 42});
  });

  testWidgets('badge notifications just mark read (no dead-end navigation)',
      (tester) async {
    final opened = <RouteSettings>[];
    await tester.pumpWidget(app(opened: opened));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('notification_3')));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
  });

  testWidgets('mark all read clears every dot and the badge', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('mark_all_read')));
    await tester.pumpAndSettle();
    expect(backend.requestsTo('POST', '/api/v1/notifications/read-all'),
        hasLength(1));
    expect(find.byKey(const Key('unread_dot_1')), findsNothing);
    expect(find.byKey(const Key('unread_dot_2')), findsNothing);
    expect(find.byKey(const Key('mark_all_read')), findsNothing);
    expect(NotificationCenter.instance.unread, 0);
  });

  testWidgets('pages with the cursor', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final more = find.text('Load more');
    await tester.scrollUntilVisible(more, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(
        backend
            .requestsTo('GET', '/api/v1/notifications')
            .last
            .url
            .queryParameters['cursor'],
        'page2');
    expect(find.text('Season 2 starts Monday'), findsOneWidget);
    expect(find.text('Load more'), findsNothing);
  });

  testWidgets('"coming soon" until the backend ships notifications',
      (tester) async {
    final bare = FakeBackend();
    await tester.pumpWidget(MaterialApp(
      home: NotificationsScreen(
          service: NotificationsService(client: bare.apiClient())),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('coming soon'), findsOneWidget);
  });

  group('NotificationCenter', () {
    testWidgets('polls the unread count while active', (tester) async {
      final center = NotificationCenter.instance..start();
      await tester.pump();
      expect(center.unread, 2);

      feed.first['read'] = true;
      await tester.pump(NotificationCenter.pollInterval);
      await tester.pump();
      expect(center.unread, 1);
      expect(
          backend
              .requestsTo('GET', '/api/v1/notifications/unread-count')
              .length,
          2);

      center.stop();
      expect(center.unread, 0);
      await tester.pump(NotificationCenter.pollInterval * 2);
      expect(
          backend
              .requestsTo('GET', '/api/v1/notifications/unread-count')
              .length,
          2);
    });

    testWidgets('stops polling when the backend has no notifications',
        (tester) async {
      final bare = FakeBackend();
      final center = NotificationCenter.instance
        ..configure(service: NotificationsService(client: bare.apiClient()))
        ..start();
      await tester.pump();
      expect(center.available, isFalse);
      await tester.pump(NotificationCenter.pollInterval * 3);
      expect(bare.requests, hasLength(1));
    });
  });

  testWidgets('home bell shows the unread badge and opens the feed',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final location = DeviceLocationService(platform: FakeGeolocatorPlatform());
    await location.resetLocationEnabled();
    NotificationCenter.instance.setUnread(3);
    await tester.pumpWidget(MaterialApp(
      home: HomeMapScreen(
        territoriesService: TerritoriesService(client: backend.apiClient()),
        locationService: location,
      ),
      onGenerateRoute: (s) =>
          MaterialPageRoute(builder: (_) => Text('route:${s.name}')),
    ));
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byKey(const Key('notification_bell')),
            matching: find.text('3')),
        findsOneWidget);
    await tester.tap(find.byKey(const Key('notification_bell')));
    await tester.pumpAndSettle();
    expect(find.text('route:/notifications'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
