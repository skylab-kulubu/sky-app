import 'dart:developer';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sky_app/core/constants/app_colors.dart';
import 'package:sky_app/core/constants/app_icons.dart';
import 'package:sky_app/core/constants/app_paddings.dart';
import 'package:sky_app/core/models/link_item.dart';
import 'package:sky_app/core/services/api_exception.dart';
import 'package:sky_app/core/services/webview_service.dart';
import 'package:sky_app/core/widgets/app_icon.dart';
import 'package:sky_app/core/widgets/page_message.dart';
import 'package:sky_app/core/widgets/tile_group.dart';
import 'package:sky_app/features/profile/data/models/certificate.dart';
import 'package:sky_app/features/profile/data/services/certificate_service.dart';
import 'package:sky_app/features/profile/presentation/widgets/certificate_actions_sheet.dart';
import 'package:sky_app/features/profile/presentation/widgets/certificate_tile.dart';
import 'package:sky_app/core/widgets/sky_refresh_indicator.dart';

part 'certificates_pagemodel.dart';

/// Katılım sertifikaları; geçerli ve iptal edilmişler birlikte. Dokununca
/// PDF, doğrulama ve paylaşma.
class CertificatesPage extends StatefulWidget {
  const CertificatesPage({super.key});

  @override
  State<CertificatesPage> createState() => _CertificatesPageState();
}

class _CertificatesPageState extends CertificatesPagemodel {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sertifikalar'),
        leading: IconButton(
          icon: const AppIcon(AppIcons.arrowBack),
          onPressed: () => context.pop(),
        ),
      ),
      body: SkyRefreshIndicator(onRefresh: onRefresh, child: _body()),
    );
  }

  Widget _body() {
    if (isLoading) {
      return _scrollable(
        const Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    final error = this.error;
    if (error != null && certificates.isEmpty) {
      return _scrollable(
        PageMessage(
          icon: error.isConnectivityIssue ? AppIcons.wifiOff : AppIcons.warning,
          title: 'Sertifikalar Yüklenemedi',
          message: error.userMessage,
          onRetry: onRetry,
        ),
      );
    }

    if (certificates.isEmpty) {
      return _scrollable(
        const PageMessage(
          icon: AppIcons.certificate,
          title: 'Henüz Sertifika Yok',
          message:
              'Katıldığın etkinliklerin sertifikaları hazır olduğunda burada '
              'görünecek.',
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppPaddings.mainPaddingAll,
      children: [
        TileGroup(
          children: [
            for (final certificate in certificates)
              CertificateTile(
                certificate: certificate,
                onTap: () => onCertificateTap(certificate),
              ),
          ],
        ),
      ],
    );
  }

  /// Liste dışındaki durumlar da aşağı çekilebilsin diye kaydırılabilir.
  Widget _scrollable(Widget child) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
    );
  }
}
