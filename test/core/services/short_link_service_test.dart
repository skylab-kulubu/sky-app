import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sky_app/core/services/handoff_service.dart';
import 'package:sky_app/core/services/short_link_service.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.status, {this.location});

  final int status;
  final String? location;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      '',
      status,
      headers: {
        if (location != null) 'location': [location!],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final shortLink = Uri.parse('https://skyl.app/mobilab');

  Future<Uri> resolve(int status, {String? location}) {
    final dio = Dio()
      ..httpClientAdapter = _FakeAdapter(status, location: location);
    return ShortLinkService.resolve(shortLink, dio: dio);
  }

  test('yalnız skyl.app kısa bağlantı sayılır', () {
    expect(ShortLinkService.isShortLink(shortLink), isTrue);
    expect(
      ShortLinkService.isShortLink(Uri.parse('https://yildizskylab.com')),
      isFalse,
    );
  });

  test('SKYFORMS yönlendirmesi girişli açılacak yolu verir', () async {
    final target = await resolve(
      302,
      location: 'https://forms.yildizskylab.com/0ff65a8b',
    );
    expect(
      HandoffService.pathOf(HandoffTarget.forms, target.toString()),
      '/0ff65a8b',
    );
  });

  test('başka siteye yönlendirme SKYFORMS sayılmaz', () async {
    final target = await resolve(302, location: 'https://example.com/form');
    expect(target.host, 'example.com');
    expect(
      HandoffService.pathOf(HandoffTarget.forms, target.toString()),
      isNull,
    );
  });

  test('bağlantı yoksa ya da https değilse kendisi döner', () async {
    expect(await resolve(404), shortLink);
    expect(await resolve(302, location: 'javascript:alert(1)'), shortLink);
  });
}
