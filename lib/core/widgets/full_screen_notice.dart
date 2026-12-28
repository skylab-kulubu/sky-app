import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sky_app/core/constants/app_assets.dart';
import 'package:sky_app/core/constants/app_paddings.dart';
import 'package:sky_app/core/constants/app_sizes.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';
import 'package:sky_app/core/widgets/sky_button.dart';

/// Uygulamanın yerine geçen tam ekran bilgi: logo, başlık, açıklama ve tek
/// eylem ([WideScreenGate], [UpdateGate]).
class FullScreenNotice extends StatelessWidget {
  const FullScreenNotice({
    super.key,
    required this.title,
    required this.message,
    required this.buttonText,
    required this.onPressed,
  });

  final String title;
  final String message;
  final String buttonText;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isWide =
        MediaQuery.sizeOf(context).width >= AppSizes.wideScreenBreakpoint;
    return Material(
      color: context.backgroundColor,
      child: isWide ? _wide(context) : _phone(context),
    );
  }

  /// Bilgisayarda buton metnin altında; ekranın dibinde metinden kopardı.
  Widget _wide(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: AppPaddings.mainPaddingAll,
        child: SizedBox(
          width: AppSizes.fullScreenNotice,
          child: Column(
            children: [
              _content(context),
              const SizedBox(height: AppSizes.largeSpace),
              _button(),
            ],
          ),
        ),
      ),
    );
  }

  /// Telefonda buton giriş sayfasındaki yerinde.
  Widget _phone(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: AppPaddings.authContent,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(child: _content(context)),
              ),
            ),
            _button(),
            const SizedBox(height: AppSizes.sectionSpace),
          ],
        ),
      ),
    );
  }

  Widget _button() => SkyButton(text: buttonText, onPressed: onPressed);

  Widget _content(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          AppAssets.skylab,
          width: AppSizes.fullScreenNoticeLogo,
          height: AppSizes.fullScreenNoticeLogo,
          // Logo beyaz monokrom; açık temada metin rengine boyanıyor.
          colorFilter: ColorFilter.mode(context.textPrimary, BlendMode.srcIn),
        ),
        const SizedBox(height: AppSizes.largeSpace),
        Text(
          title,
          textAlign: TextAlign.center,
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: AppSizes.bigSpace),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.textTheme.bodyMedium?.copyWith(
            color: context.textSecondary,
          ),
        ),
      ],
    );
  }
}
