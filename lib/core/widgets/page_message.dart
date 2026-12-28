import 'package:material_ui/material_ui.dart';
import 'package:sky_app/core/constants/app_paddings.dart';
import 'package:sky_app/core/constants/app_sizes.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';
import 'package:sky_app/core/widgets/app_icon.dart';
import 'package:sky_app/core/widgets/sky_button.dart';

/// Sayfayı kaplayan hata ya da boş durum: ortada ikon, başlık ve açıklama.
/// [onRetry] verilirse "Tekrar Dene" giriş sayfasındaki butonun yerinde, altta.
class PageMessage extends StatelessWidget {
  const PageMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
    this.isRetrying = false,
    this.secondaryAction,
    this.aboveNavBar = false,
  });

  final String icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;
  final bool isRetrying;

  /// "Tekrar Dene"nin altındaki ikinci yol; butonun yerini değiştirmiyor.
  final Widget? secondaryAction;

  /// Sekme sayfalarında buton yüzen navbar'ın üstünde, gölgesine değmeden
  /// duruyor.
  final bool aboveNavBar;

  @override
  Widget build(BuildContext context) {
    final texts = Center(
      child: SingleChildScrollView(
        padding: AppPaddings.mainPaddingAll,
        child: _texts(context),
      ),
    );
    if (onRetry == null) return texts;

    return SafeArea(
      child: Padding(
        padding: AppPaddings.authContent,
        child: Column(
          children: [
            Expanded(child: texts),
            SkyButton(
              text: 'Tekrar Dene',
              onPressed: onRetry,
              isLoading: isRetrying,
            ),
            SizedBox(
              height: aboveNavBar ? AppSizes.largeSpace : AppSizes.sectionSpace,
              child: secondaryAction,
            ),
          ],
        ),
      ),
    );
  }

  Widget _texts(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: AppSizes.iconLarge, color: context.textTertiary),
        const SizedBox(height: AppSizes.bigSpace),
        Text(
          title,
          textAlign: TextAlign.center,
          style: context.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSizes.smallSpace),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.textTheme.bodyMedium?.copyWith(
            color: context.textTertiary,
          ),
        ),
      ],
    );
  }
}
