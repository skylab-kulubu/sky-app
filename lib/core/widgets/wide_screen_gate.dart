import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:sky_app/core/constants/app_sizes.dart';
import 'package:sky_app/core/widgets/full_screen_notice.dart';

/// Web'de geniş ekranda (bilgisayar, tablet yatay) uygulamanın yerine
/// telefonda açılması gerektiğini söyleyen bir uyarı gösterir; "Yine de devam
/// et" ile bu oturum boyunca uygulama açılır. Mobil platformlarda [child]'ı
/// olduğu gibi döndürür.
class WideScreenGate extends StatefulWidget {
  const WideScreenGate({super.key, required this.child});

  final Widget child;

  @override
  State<WideScreenGate> createState() => _WideScreenGateState();
}

class _WideScreenGateState extends State<WideScreenGate> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    final isWide =
        MediaQuery.sizeOf(context).width >= AppSizes.wideScreenBreakpoint;
    if (!kIsWeb) return widget.child;

    final showNotice = isWide && !_dismissed;
    // Uygulama uyarının arkasında yaşıyor; pencere genişleyince açık sayfa ve
    // yarım form kaybolmasın.
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: showNotice, child: widget.child),
        if (showNotice) _notice(),
      ],
    );
  }

  Widget _notice() {
    return FullScreenNotice(
      title: 'SkyApp telefon için tasarlandı',
      message:
          'En iyi görünüm için app.yildizskylab.com adresini telefonundan aç.',
      buttonText: 'Yine de devam et',
      onPressed: () => setState(() => _dismissed = true),
    );
  }
}
