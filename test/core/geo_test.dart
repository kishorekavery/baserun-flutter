import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:run_to_claim/core/utils/geo.dart';

void main() {
  group('Geo.parseWkt', () {
    test('parses backend POLYGON with and without a space', () {
      const a =
          'POLYGON((80.2707 13.0827, 80.2707 13.0937, 80.2817 13.0937, 80.2707 13.0827))';
      const b =
          'POLYGON ((80.270 13.082, 80.271 13.083, 80.272 13.082, 80.270 13.082))';
      expect(Geo.parseWkt(a).first, const LatLng(13.0827, 80.2707));
      expect(Geo.parseWkt(b), hasLength(4));
    });

    test('takes the outer ring of a MULTIPOLYGON', () {
      const wkt =
          'MULTIPOLYGON(((1 2, 3 4, 5 6, 1 2)), ((10 20, 30 40, 50 60, 10 20)))';
      final pts = Geo.parseWkt(wkt);
      expect(pts, hasLength(4));
      expect(pts.first, const LatLng(2, 1));
    });

    test('returns [] for empty or malformed input', () {
      expect(Geo.parseWkt(null), isEmpty);
      expect(Geo.parseWkt(''), isEmpty);
      expect(Geo.parseWkt('POLYGON((abc def, 1 2))'), isEmpty);
      // The api.md sample literally contains "..." — must not crash.
      expect(Geo.parseWkt('POLYGON ((80.270 13.082, 80.271 13.083, ...))'),
          isEmpty);
    });

    test('round-trips through toWkt and closes the ring', () {
      const pts = [LatLng(13.0, 80.0), LatLng(13.1, 80.0), LatLng(13.1, 80.1)];
      final wkt = Geo.toWkt(pts);
      final back = Geo.parseWkt(wkt);
      expect(back.first, back.last);
      expect(back, hasLength(4));
    });
  });

  test('polygonAreaKm2 of a ~1.1 km square', () {
    const square = [
      LatLng(13.0, 80.0),
      LatLng(13.01, 80.0),
      LatLng(13.01, 80.01),
      LatLng(13.0, 80.01),
    ];
    expect(Geo.polygonAreaKm2(square), closeTo(1.2, 0.05));
  });

  test('RunFormat', () {
    expect(RunFormat.duration(65), '01:05');
    expect(RunFormat.duration(3725), '1:02:05');
    expect(RunFormat.pace(390, 1.0), "6'30\"");
    expect(RunFormat.pace(10, 0), "--'--\"");
    expect(RunFormat.area(0.45), '0.45 km²');
    expect(RunFormat.area(0.0012), '1200 m²');
  });
}
