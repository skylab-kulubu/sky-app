import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sky_app/core/services/api_exception.dart';
import 'package:sky_app/core/services/core_api.dart';
import 'package:sky_app/features/profile/data/models/skypass_wallet.dart';
import 'package:url_launcher/url_launcher.dart';

/// SkyPass cüzdan işlemleri; kartı ve ekleme bağlantılarını saklamaz.
class SkyPassWalletService {
  SkyPassWalletService._();

  static const _channel = MethodChannel('com.yildizskylab.app/skypass_wallet');
  static const _path = '/skypass/wallet';
  static const _timeout = Duration(seconds: 40);

  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  /// Bu telefonda açılabilen cüzdanları döner.
  static Future<Set<SkyPassWallet>> installedWallets() async {
    if (!isSupportedPlatform) return {};
    try {
      final names = await _channel.invokeListMethod<String>('availableWallets');
      return {
        for (final wallet in SkyPassWallet.values)
          if (names?.contains(wallet.name) ?? false) wallet,
      };
    } on MissingPluginException {
      return {};
    } on PlatformException {
      return {};
    }
  }

  /// Sunucudaki yayın ve kart durumunu alır. Eski core sürümünde özellik yoktur.
  static Future<Map<SkyPassWallet, SkyPassWalletStatus>> status() async {
    try {
      final data = CoreApi.object(
        await CoreApi.get(_path),
        what: 'cüzdan durumu',
      );
      return {
        for (final wallet in SkyPassWallet.values)
          wallet: SkyPassWalletStatus.fromJson(data[wallet.name]),
      };
    } on ApiException catch (error) {
      if (error.statusCode == 404) return {};
      rethrow;
    }
  }

  /// Ekleme ekranını açar; kullanıcının kartı kaydettiğini varsaymaz.
  static Future<void> add(
    SkyPassWallet wallet, {
    required bool Function() canPresent,
  }) async {
    final path = '$_path/${wallet.name}';
    if (wallet == SkyPassWallet.apple) {
      final bytes = await CoreApi.postBytes(
        path,
        contentType: 'application/vnd.apple.pkpass',
        receiveTimeout: _timeout,
      );
      if (canPresent()) {
        await _channel.invokeMethod<void>(
          'addApplePass',
          Uint8List.fromList(bytes),
        );
      }
      return;
    }

    final response = await CoreApi.post(path, receiveTimeout: _timeout);
    final data = CoreApi.object(response, what: 'cüzdan bağlantısı');
    if (!canPresent()) return;
    final value = data['saveUrl'];
    final url = value is String ? Uri.tryParse(value) : null;
    final (host, pathPrefix) = switch (wallet) {
      SkyPassWallet.google => ('pay.google.com', '/gp/v/save/'),
      SkyPassWallet.samsung => ('a.swallet.link', '/atw/v3/'),
      SkyPassWallet.apple => throw StateError(
        'Apple Wallet bağlantı kullanmaz',
      ),
    };
    if (url == null ||
        url.scheme != 'https' ||
        url.host != host ||
        url.userInfo.isNotEmpty ||
        url.port != 443 ||
        !url.path.startsWith(pathPrefix) ||
        url.path.length == pathPrefix.length ||
        !await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw const ApiException(
        ApiErrorType.unknown,
        userText: 'Cüzdan açılmadı. Tekrar dene veya SkyPass QR’ını kullan.',
      );
    }
  }

  /// Kartı sunucuda iptal eder; eski kartın kapıda çalışmasını durdurur.
  static Future<void> revoke(SkyPassWallet wallet) =>
      CoreApi.delete('$_path/${wallet.name}', receiveTimeout: _timeout);
}
