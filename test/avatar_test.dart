import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:run_to_claim/core/widgets/runner_avatar.dart';
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/avatar_service.dart';
import 'package:run_to_claim/data/services/friends_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/data/services/users_service.dart';
import 'package:run_to_claim/features/profile/avatar_crop_screen.dart';
import 'package:run_to_claim/features/profile/profile_screen.dart';

import 'helpers/fake_backend.dart';

/// Never touches the network or a cache directory.
class _OfflineCacheManager implements BaseCacheManager {
  @override
  Stream<FileResponse> getFileStream(String url,
          {String? key,
          Map<String, String>? headers,
          bool withProgress = false}) =>
      Stream.error(Exception('offline in tests'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Uint8List _testPhoto({int w = 1200, int h = 800, bool alpha = false}) {
  final image = img.Image(width: w, height: h, numChannels: alpha ? 4 : 3);
  img.fill(image,
      color: alpha ? img.ColorRgba8(0, 0, 0, 0) : img.ColorRgb8(30, 120, 200));
  img.fillRect(image,
      x1: w ~/ 4,
      y1: h ~/ 4,
      x2: w * 3 ~/ 4,
      y2: h * 3 ~/ 4,
      color: img.ColorRgb8(240, 80, 40));
  image.exif.gpsIfd['GPSLatitude'] = img.IfdValueRational(13, 1);
  return alpha ? img.encodePng(image) : img.encodeJpg(image);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => RunnerAvatar.cacheManager = _OfflineCacheManager());

  group('RunnerAvatar', () {
    test('initials', () {
      expect(RunnerAvatar.initialsFor('Vikram R'), 'VR');
      expect(RunnerAvatar.initialsFor('chennairunner'), 'C');
      expect(RunnerAvatar.initialsFor('meena.run'), 'MR');
      expect(RunnerAvatar.initialsFor('  '), '');
      expect(RunnerAvatar.initialsFor(null), '');
    });

    testWidgets('falls back to initials and draws a ring', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: RunnerAvatar(
            url: '',
            name: 'Vikram R',
            color: Colors.cyan,
            radius: 30,
            ring: true),
      ));
      expect(find.text('VR'), findsOneWidget);
    });

    testWidgets('broken photo URLs show initials, not an error',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Center(
          child: RunnerAvatar(
              url: 'https://x.test/a.jpg', name: 'Priya', color: Colors.pink),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('P'), findsOneWidget);
    });
  });

  group('image pipeline', () {
    test('crop math maps the visible square back to source pixels', () {
      // 1200x800 image in a 300px viewport: cover scale = 300/800.
      const cover = 300 / 800;
      final centered = Matrix4.identity()
        ..translateByDouble(-(1200 * cover - 300) / 2, 0, 0, 1);
      final a = cropFromTransform(
          transform: centered, viewport: 300, coverScale: cover);
      expect(a.left, closeTo(200, 0.01));
      expect(a.top, closeTo(0, 0.01));
      expect(a.size, closeTo(800, 0.01));

      final zoomed = Matrix4.identity()
        ..translateByDouble(-150, -150, 0, 1)
        ..scaleByDouble(2, 2, 1, 1);
      final b = cropFromTransform(
          transform: zoomed, viewport: 300, coverScale: cover);
      expect(b.size, closeTo(400, 0.01));
      expect(b.left, closeTo(200, 0.01));
      expect(b.top, closeTo(200, 0.01));
    });

    test('output is a 512px square JPEG with metadata stripped', () {
      final jpeg = prepareAvatarJpeg(
          _testPhoto(), const AvatarCrop(left: 200, top: 0, size: 800));
      final out = img.decodeJpg(jpeg)!;
      expect(out.width, 512);
      expect(out.height, 512);
      expect(out.exif.isEmpty, isTrue);
      expect(jpeg.length, lessThan(150 * 1024));
    });

    test('transparent PNGs are flattened onto white', () {
      final jpeg = prepareAvatarJpeg(_testPhoto(alpha: true),
          const AvatarCrop(left: 0, top: 0, size: 800));
      final corner = img.decodeJpg(jpeg)!.getPixel(2, 2);
      expect(corner.r, greaterThan(240));
      expect(corner.g, greaterThan(240));
    });

    test('out-of-range crops are clamped, small images are not upscaled', () {
      final jpeg = prepareAvatarJpeg(_testPhoto(w: 300, h: 200),
          const AvatarCrop(left: 900, top: -50, size: 5000));
      final out = img.decodeJpg(jpeg)!;
      expect(out.width, 200);
      expect(out.height, 200);
    });

    test('non-images are rejected clearly', () {
      expect(
          () => prepareAvatarJpeg(Uint8List.fromList([1, 2, 3]),
              const AvatarCrop(left: 0, top: 0, size: 10)),
          throwsFormatException);
    });

    test('upload is multipart/form-data with the token', () async {
      final backend = FakeBackend();
      backend.on(
          'POST /api/v1/users/me/avatar',
          (_) => FakeBackend.json({
                'user_id': '14',
                'username': 'chennairunner',
                'territory_color': '#00E5FF',
                'avatar_url': 'https://cdn.test/avatars/14/v2.jpg',
                'message': 'Profile photo updated',
              }));
      final res = await AvatarService(client: backend.apiClient())
          .upload(Uint8List.fromList([0xFF, 0xD8, 0xFF]));
      final req = backend.requestsTo('POST', '/api/v1/users/me/avatar').single;
      expect(req.headers['content-type'],
          startsWith('multipart/form-data; boundary='));
      expect(req.headers['Authorization'], 'Bearer test_token');
      final body = String.fromCharCodes(req.bodyBytes);
      expect(body, contains('name="file"; filename="avatar.jpg"'));
      expect(body, contains('content-type: image/jpeg'));
      expect(res.avatarUrl, 'https://cdn.test/avatars/14/v2.jpg');
    });
  });

  group('profile photo flow', () {
    late FakeBackend backend;
    late Map<String, dynamic> profile;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      backend = FakeBackend();
      profile = Map.of(FakeBackend.profile);
      backend.on('GET /users/me', (_) => FakeBackend.json(profile));
      ApiConfig.setTokenStore(InMemoryTokenStore('test_token'));
      SessionService.instance
        ..configure(
          auth: AuthService(client: backend.apiClient()),
          users: UsersService(client: backend.apiClient()),
        )
        ..setUser(FullUserProfileResponse.fromJson(profile));
    });

    Future<void> pumpProfile(WidgetTester tester, AvatarService avatars) async {
      await tester.pumpWidget(MaterialApp(
        home: ProfileScreen(
          usersService: UsersService(client: backend.apiClient()),
          friendsService: FriendsService(client: backend.apiClient()),
          avatarService: avatars,
        ),
      ));
      await tester.pumpAndSettle();
    }

    /// The cropper decodes the photo on the real event loop.
    Future<void> openCropper(WidgetTester tester) async {
      final ready = find.byType(InteractiveViewer);
      for (var i = 0; i < 50 && ready.evaluate().isEmpty; i++) {
        await tester
            .runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(ready, findsOneWidget);
      // Taps are ignored while the cropper's page transition is running.
      await tester.pumpAndSettle();
    }

    // Same pipeline as production, minus the isolate (which the widget
    // tester's fake clock can't drive reliably).
    AvatarService avatarsWith(Uint8List? picked) => AvatarService(
          client: backend.apiClient(),
          picker: (_) async => picked,
          processor: (bytes, crop) async => prepareAvatarJpeg(bytes, crop),
        );

    testWidgets('pick → crop → upload, with an instant preview',
        (tester) async {
      backend.on('POST /api/v1/users/me/avatar', (_) {
        profile['avatar_url'] = 'https://cdn.test/avatars/14/v2.jpg';
        return FakeBackend.json(
            {...profile, 'user_id': '14', 'message': 'Profile photo updated'});
      });
      await pumpProfile(tester, avatarsWith(_testPhoto()));

      await tester.tap(find.byKey(const Key('editable_avatar')));
      await tester.pumpAndSettle();
      expect(find.text('Take photo'), findsOneWidget);
      expect(find.text('Remove photo'), findsNothing); // no photo yet

      await tester.tap(find.text('Choose from library'));
      await openCropper(tester);
      expect(find.text('Move and scale'), findsOneWidget);

      await tester.tap(find.byKey(const Key('avatar_crop_done')));
      // compute() runs in a real isolate.
      for (var i = 0;
          i < 100 &&
              backend.requestsTo('POST', '/api/v1/users/me/avatar').isEmpty;
          i++) {
        await tester
            .runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      final upload =
          backend.requestsTo('POST', '/api/v1/users/me/avatar').single;
      final jpeg = upload.bodyBytes;
      expect(jpeg.length, lessThan(200 * 1024));
      expect(find.text('Profile photo updated'), findsOneWidget);
      expect(SessionService.instance.user?.avatarUrl,
          'https://cdn.test/avatars/14/v2.jpg');
    });

    testWidgets('cancelling the picker changes nothing', (tester) async {
      await pumpProfile(tester, avatarsWith(null));
      await tester.tap(find.byKey(const Key('editable_avatar')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take photo'));
      await tester.pumpAndSettle();
      expect(find.text('Move and scale'), findsNothing);
      expect(backend.requests.where((r) => r.url.path.contains('avatar')),
          isEmpty);
    });

    testWidgets('shows "coming soon" until the backend supports uploads',
        (tester) async {
      await pumpProfile(tester, avatarsWith(_testPhoto()));
      await tester.tap(find.byKey(const Key('editable_avatar')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from library'));
      await openCropper(tester);
      await tester.tap(find.byKey(const Key('avatar_crop_done')));
      for (var i = 0;
          i < 100 &&
              backend.requestsTo('POST', '/api/v1/users/me/avatar').isEmpty;
          i++) {
        await tester
            .runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('Photo uploads are coming soon.'), findsOneWidget);
    });

    testWidgets('remove photo asks first and calls DELETE', (tester) async {
      profile['avatar_url'] = 'https://cdn.test/avatars/14/v1.jpg';
      SessionService.instance
          .setUser(FullUserProfileResponse.fromJson(profile));
      backend.on('DELETE /api/v1/users/me/avatar', (_) {
        profile['avatar_url'] = '';
        return FakeBackend.json(
            {...profile, 'user_id': '14', 'message': 'Profile photo removed'});
      });
      await pumpProfile(tester, avatarsWith(null));

      await tester.tap(find.byKey(const Key('editable_avatar')));
      await tester.pumpAndSettle();
      expect(find.text('View photo'), findsOneWidget);
      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(backend.requestsTo('DELETE', '/api/v1/users/me/avatar'),
          hasLength(1));
      expect(find.text('VR'), findsOneWidget); // initials are back
    });
  });
}
