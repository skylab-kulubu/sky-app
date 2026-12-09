import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sky_app/core/constants/app_assets.dart';
import 'package:sky_app/core/constants/app_paddings.dart';
import 'package:sky_app/core/constants/app_sizes.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';
import 'package:sky_app/core/widgets/sky_button.dart';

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
    if (!kIsWeb || _dismissed || !isWide) return widget.child;

    return _notice(context);
  }

  Widget _notice(BuildContext context) {
    return Material(
      color: context.backgroundColor,
      child: Center(
        child: SingleChildScrollView(
          padding: AppPaddings.mainPaddingAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.wideScreenNotice,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  AppAssets.skylab,
                  width: AppSizes.wideScreenLogo,
                  height: AppSizes.wideScreenLogo,
                  // Logo beyaz monokrom; açık temada metin rengine boyanıyor.
                  colorFilter: ColorFilter.mode(
                    context.textPrimary,
                    BlendMode.srcIn,
                  ),
                ),
                const SizedBox(height: AppSizes.largeSpace),
                Text(
                  'SkyApp telefon için tasarlandı',
                  textAlign: TextAlign.center,
                  style: context.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSizes.bigSpace),
                Text(
                  'En iyi görünüm için app.yildizskylab.com adresini '
                  'telefonundan aç.',
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSizes.largeSpace),
                SkyButton(
                  text: 'Yine de devam et',
                  onPressed: () => setState(() => _dismissed = true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
