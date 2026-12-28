import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sky_app/core/constants/app_version.dart';
import 'package:sky_app/core/services/update_service.dart';

void main() {
  const store = 'https://apps.apple.com/tr/app/skyapp/id6814198138';

  Uri? check(Object? minVersion, String version, {Object? url = store}) =>
      UpdateService.storeUrlIfOutdated(
        {
          'minVersion': minVersion,
          'storeUrl': {'ios': url, 'android': null},
        },
        platform: 'ios',
        version: version,
      );

  test('appVersion pubspec sürümüyle aynı', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version: ([\d.]+)',
      multiLine: true,
    ).firstMatch(pubspec)?.group(1);
    expect(appVersion, version);
  });

  test('yalnız en düşük sürümden eskisi engellenir', () {
    expect(check('0.2.0', '0.1.1'), Uri.parse(store));
    expect(check('0.10.0', '0.9.0'), Uri.parse(store));
    expect(check('0.1.1', '0.1.1'), isNull);
    expect(check('0.1.0', '0.1.1'), isNull);
    expect(check('0.1.0', '0.1'), isNull);
  });

  test('mağaza adresi ya da okunur sürüm yoksa engellenmez', () {
    expect(check('9.0.0', '0.1.1', url: null), isNull);
    expect(check(null, '0.1.1'), isNull);
    expect(check('yeni', '0.1.1'), isNull);
    expect(
      UpdateService.storeUrlIfOutdated('x', platform: 'ios', version: '0.1.1'),
      isNull,
    );
  });
}
