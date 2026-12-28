import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:sky_app/core/constants/app_version.dart';
import 'package:sky_app/core/services/core_api.dart';

/// Bu sürümün artık desteklenip desteklenmediğini core'a sorar
/// (`GET /v1/client-config`, `core-backend/docs/client-config.md`).
class UpdateService {
  UpdateService._();

  /// Güncelleme zorunluysa mağaza adresi, değilse `null`. Yanıt alınamazsa ya
  /// da okunamazsa kimse engellenmiyor.
  static Future<Uri?> requiredUpdate() async {
    if (kIsWeb) return null;
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios',
      TargetPlatform.android => 'android',
      _ => null,
    };
    if (platform == null) return null;

    try {
      final body = await CoreApi.get(
        '/client-config',
        query: {'platform': platform},
      );
      return storeUrlIfOutdated(body, platform: platform, version: appVersion);
    } catch (e) {
      log('Sürüm yapılandırması alınamadı: $e');
      return null;
    }
  }

  @visibleForTesting
  static Uri? storeUrlIfOutdated(
    Object? body, {
    required String platform,
    required String version,
  }) {
    if (body is! Map) return null;
    final current = _parse(version);
    final minimum = _parse(body['minVersion']);
    final urls = body['storeUrl'];
    final value = urls is Map ? urls[platform] : null;
    final url = value is String ? Uri.tryParse(value) : null;
    if (current == null || minimum == null) return null;
    if (url == null || !url.isScheme('https')) return null;

    for (var i = 0; i < minimum.length; i++) {
      if (current[i] != minimum[i]) return current[i] < minimum[i] ? url : null;
    }
    return null;
  }

  /// `MAJOR.MINOR.PATCH`; eksik parça 0, okunamayan sürüm `null`.
  static List<int>? _parse(Object? version) {
    if (version is! String) return null;
    final parts = version.split('.').map(int.tryParse).toList();
    if (parts.length > 3 || parts.contains(null)) return null;
    return [...parts.nonNulls, for (var i = parts.length; i < 3; i++) 0];
  }
}
