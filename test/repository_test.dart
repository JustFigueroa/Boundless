import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:boundless_connect/src/services/repository.dart';
import 'package:boundless_connect/src/models/content.dart';
import 'package:boundless_connect/src/services/actions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'all bundled bilingual content parses with approved secure links',
    () async {
      SharedPreferences.setMockInitialValues({});
      final repo = DemoRepository(await SharedPreferences.getInstance());
      final c = await repo.loadContent();
      expect(c.sermons.length, 3);
      for (final m in c.ministries) {
        expect(m.title.en, isNotEmpty);
        expect(m.title.es, isNotEmpty);
        expect(Uri.parse(m.url).scheme, 'https');
      }
      expect(c.links['giving'], 'https://pushpay.com/g/boundlesschurch');
      expect(
        c.links['kidsCheckIn'],
        isEmpty,
      ); // Unknown provider must not be invented.
    },
  );
  test(
    'retries replace the same local request and clearing removes form data',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = DemoRepository(prefs);
      await repo.submit('prayerRequests', {'text': 'Sample'}, 'same');
      await repo.submit('prayerRequests', {'text': 'Sample'}, 'same');
      expect(
        (jsonDecode(prefs.getString(DemoRepository.storageKey)!) as Map).length,
        1,
      );
      await repo.clearLocalSubmissions();
      expect(prefs.getString(DemoRepository.storageKey), isNull);
    },
  );
  test('external URL action rejects HTTP and executable schemes', () async {
    for (final url in [
      'http://example.com',
      'javascript:alert(1)',
      'file:///tmp/file',
    ]) {
      await expectLater(DeviceActions().open(url), throwsArgumentError);
    }
  });
  test('bilingual fallback handles older string fields', () {
    expect(LocalText.fromJson('Boundless').es, 'Boundless');
  });
}
