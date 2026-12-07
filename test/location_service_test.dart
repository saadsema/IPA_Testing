import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:namaz_reminder/services/location_service.dart';
import 'package:namaz_reminder/services/timezone_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await TimezoneService.initialize();
  });

  test('Offline search finds Valsad for partial and full queries', () async {
    final svc = LocationService();

    for (final q in ['Valsad', 'Valsad Gujarat', 'Valsad, Gujarat, India']) {
      final matches = await svc.searchOfflineCities(q);
      expect(matches, isNotEmpty, reason: 'Failed for query "$q"');
      expect(matches.first.name, 'Valsad');
      expect(matches.first.state, 'Gujarat');
      expect(matches.first.country, 'India');
    }
  });

  test('Offline search supports other Indian cities', () async {
    final svc = LocationService();
    for (final q in ['Navsari', 'Surat', 'Ahmedabad', 'Mumbai', 'Delhi']) {
      final matches = await svc.searchOfflineCities(q);
      expect(
        matches.any((c) => c.name.toLowerCase().contains(q.toLowerCase())),
        isTrue,
        reason: 'Missing offline match for $q',
      );
    }
  });

  test(
    'Online search merges Nominatim results and falls back cleanly on error',
    () async {
      final svc = LocationService();

      final okClient = MockClient((request) async {
        return http.Response(
          jsonEncode([
            {
              'lat': '20.5992',
              'lon': '72.9342',
              'name': 'Valsad',
              'address': {
                'city': 'Valsad',
                'state': 'Gujarat',
                'country': 'India',
              },
            },
            {
              'lat': '21.1167',
              'lon': '73.4000',
              'name': 'Vyara',
              'address': {
                'town': 'Vyara',
                'state': 'Gujarat',
                'country': 'India',
              },
            },
          ]),
          200,
        );
      });

      final okRes = await svc.searchLocations('Valsad', httpClient: okClient);
      expect(okRes.onlineAttempted, isTrue);
      expect(okRes.onlineFailed, isFalse);
      expect(okRes.results.any((c) => c.name == 'Valsad'), isTrue);

      final failClient = MockClient((_) async => http.Response('Error', 503));
      final failRes = await svc.searchLocations(
        'Valsad',
        httpClient: failClient,
      );
      expect(failRes.onlineAttempted, isTrue);
      expect(failRes.onlineFailed, isTrue);
      expect(failRes.results.any((c) => c.name == 'Valsad'), isTrue);
      expect(failRes.noticeMessage, isNotNull);
    },
  );
}
