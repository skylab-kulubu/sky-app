import 'dart:developer';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart' as custom_tabs;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';
import 'package:sky_app/core/models/link_item.dart';
import 'package:sky_app/core/services/handoff_service.dart';
import 'package:sky_app/core/services/short_link_service.dart';
import 'package:sky_app/core/widgets/handoff_sheet.dart';
import 'package:sky_app/features/auth/presentation/providers/user_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class WebviewService {
  /// Android'de sheet'in üst köşeleri. Chrome 16'dan büyüğünü kabul etmiyor;
  /// iOS'taki kadar yuvarlak olamıyor, verilebilecek en yuvarlağı bu.
  static const int _sheetCornerRadius = 16;

  /// Kısa bağlantı çözülürken butona yeniden basılırsa ikinci sheet açılmasın.
  static bool _isResolving = false;

  /// Bağlantıyı alttan açılan bir tarayıcı sheet'inde açar: Android'de Partial
  /// Custom Tabs, iOS'ta `SFSafariViewController`.
  ///
  /// WebView değil tarayıcı, çünkü girişteki Keycloak çerezini paylaşıyor ve
  /// kulüp siteleri yeniden şifre sormuyor (bkz.
  /// `AuthService._externalUserAgent`). Android'de sheet Chrome 107+ istiyor,
  /// yoksa tam ekran; hiç açılamazsa uygulamanın webview sayfası.
  ///
  /// SKYFORMS istisna: tarayıcıdaki Keycloak oturumu uygulamanınkinden önce
  /// doluyor ve site kendiliğinden giriş başlatmıyor. Giriş yapmış kullanıcıya
  /// [HandoffSheet] ile açılıyor; SKYFORMS'a giden kısa bağlantılar da öyle.
  static Future<void> openLink(BuildContext context, LinkItem link) async {
    var uri = Uri.tryParse(link.url.trim());
    // Adreslerin bir kısmını kullanıcılar yazıyor (LinkedIn, kayıt formu);
    // bozuk ya da web dışı bir adres uygulamayı düşürmesin.
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
      log('Geçersiz bağlantı: ${link.name}');
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(const SnackBar(content: Text('Bağlantı açılamadı.')));
      return;
    }

    if (kIsWeb) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }

    if (context.read<UserProvider>().user != null) {
      if (ShortLinkService.isShortLink(uri)) {
        if (_isResolving) return;
        _isResolving = true;
        uri = await ShortLinkService.resolve(uri);
        _isResolving = false;
        if (!context.mounted) return;
      }

      final formsPath = HandoffService.pathOf(
        HandoffTarget.forms,
        uri.toString(),
      );
      if (formsPath != null) {
        await HandoffSheet.show(
          context,
          target: HandoffTarget.forms,
          path: formsPath,
        );
        return;
      }
    }

    try {
      await custom_tabs.launchUrl(
        uri,
        customTabsOptions: _customTabsOptions(context),
        safariVCOptions: _safariOptions(context),
      );
      return;
    } catch (_) {
      // Tarayıcı bulunamadı ya da açılamadı; aşağıda webview'a düşülüyor.
    }

    if (!context.mounted) return;
    context.push(
      '/webview',
      extra: {'url': uri.toString(), 'title': link.name},
    );
  }

  static custom_tabs.CustomTabsOptions _customTabsOptions(
    BuildContext context,
  ) {
    return custom_tabs.CustomTabsOptions.partial(
      configuration: custom_tabs.PartialCustomTabsConfiguration.bottomSheet(
        // Durum çubuğunun hemen altına kadar; oranla (%90) verilince appbar açıkta
        // kalıyordu.
        initialHeight:
            MediaQuery.sizeOf(context).height -
            MediaQuery.paddingOf(context).top,
        cornerRadius: _sheetCornerRadius,
      ),
      colorSchemes: custom_tabs.CustomTabsColorSchemes.defaults(
        toolbarColor: context.backgroundColor,
      ),
      showTitle: true,
      // Giriş, varsayılan tarayıcının Custom Tabs'ında yapıldı; çerez orada.
      // Paket kendi hâline bırakılırsa Chrome'u seçebiliyor ve varsayılan
      // tarayıcı başkaysa (Samsung Internet vb.) oturum görünmüyor.
      browser: const custom_tabs.CustomTabsBrowserConfiguration(
        prefersDefaultBrowser: true,
      ),
    );
  }

  static custom_tabs.SafariViewControllerOptions _safariOptions(
    BuildContext context,
  ) {
    return custom_tabs.SafariViewControllerOptions.pageSheet(
      configuration: const custom_tabs.SheetPresentationControllerConfiguration(
        // Yalnızca büyük yükseklik. Orta da verildiğinde iOS sheet'i en
        // küçük yükseklikte, ekranın yarısında açıyordu ve paket açılış
        // yüksekliğini seçtirmiyor (`selectedDetentIdentifier` yok).
        detents: {custom_tabs.SheetPresentationControllerDetent.large},
        prefersGrabberVisible: true,
        prefersScrollingExpandsWhenScrolledToEdge: true,
        prefersEdgeAttachedInCompactHeight: true,
      ),
      // iOS 26+ Liquid Glass yüzünden bu iki renk yok sayılıyor; eski
      // sürümlerde sheet uygulamanın temasında dursun diye veriliyor.
      preferredBarTintColor: context.backgroundColor,
      preferredControlTintColor: context.textPrimary,
      dismissButtonStyle:
          custom_tabs.SafariViewControllerDismissButtonStyle.close,
    );
  }
}
