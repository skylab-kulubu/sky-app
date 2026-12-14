import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:sky_app/core/services/links_service.dart';

/// `skyl.app` kısa bağlantılarının nereye gittiğini bulur.
class ShortLinkService {
  /// Kullanıcı butona basmış bekliyor; uzarsa bağlantı olduğu gibi açılıyor.
  static const Duration _timeout = Duration(seconds: 4);

  static bool isShortLink(Uri uri) =>
      uri.host == Uri.parse(LinksService.shortLinkBase).host;

  /// [uri] yönlendirmesinin hedefini döner; yönlendirme yoksa ya da sunucuya
  /// ulaşılamazsa [uri]'nin kendisini.
  ///
  /// `ApiClient` kullanılmıyor: token API dışındaki bir adrese gitmemeli.
  static Future<Uri> resolve(Uri uri, {Dio? dio}) async {
    final client = dio ?? Dio();
    try {
      final response = await client
          .getUri<dynamic>(
            uri,
            options: Options(
              followRedirects: false,
              responseType: ResponseType.plain,
              validateStatus: (status) => status != null && status < 400,
            ),
          )
          .timeout(_timeout);
      final location = response.headers.value('location');
      final target = location == null ? null : Uri.tryParse(location);
      return target != null && target.isScheme('https') ? target : uri;
    } catch (e) {
      log('Kısa bağlantı çözülemedi: $e');
      return uri;
    } finally {
      if (dio == null) client.close(force: true);
    }
  }
}
