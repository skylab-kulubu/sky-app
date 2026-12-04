import 'package:animations/animations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sky_app/core/constants/app_paddings.dart';
import 'package:sky_app/core/constants/app_radiuses.dart';
import 'package:sky_app/core/constants/app_sizes.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';
import 'package:sky_app/features/home/data/models/news_item.dart';
import 'package:sky_app/features/home/presentation/pages/news_detail/news_detail_page.dart';
import 'package:sky_app/features/home/presentation/widgets/news_meta.dart';
import 'package:sky_app/core/widgets/cover_image.dart';

/// Haber satırı: solda kare görsel, sağda başlık ve iki satır açıklama;
/// dokununca container transform ile detaya dönüşüyor.
class NewsTile extends StatelessWidget {
  const NewsTile({super.key, required this.item});

  final NewsItem item;

  static const double _thumbnailSpacing = AppSizes.bigSpace;
  static const double _titleSpacing = AppSizes.smallSpace;
  static const double _descriptionLineHeight = 1.35;
  static const Duration _transitionDuration = Duration(milliseconds: 400);

  @override
  Widget build(BuildContext context) {
    return OpenContainer(
      // Shell'in içinde; kök navigator olmadan detay navbar'ın altında açılırdı.
      useRootNavigator: true,
      transitionDuration: _transitionDuration,
      // fadeThrough: tile küçük, kutu kısa mesafede büyüdüğü için iki içeriğin
      // üst üste binmesi karışık görünüyordu.
      transitionType: ContainerTransitionType.fadeThrough,
      // Varsayılan beyaz zemin ve yükselti; tile sayfa zemininde düz duruyor.
      closedColor: context.backgroundColor,
      openColor: context.backgroundColor,
      middleColor: context.backgroundColor,
      closedElevation: 0,
      openElevation: 0,
      closedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadiuses.tile),
      ),
      openBuilder: (_, _) => NewsDetailPage(item: item),
      closedBuilder: (context, _) => _tile(context),
    );
  }

  Widget _tile(BuildContext context) {
    return Padding(
      padding: AppPaddings.newsTile,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _thumbnail(),
          const SizedBox(width: _thumbnailSpacing),
          Expanded(child: _texts(context)),
        ],
      ),
    );
  }

  Widget _thumbnail() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadiuses.thumbnail),
      child: SizedBox(
        width: AppSizes.thumbnail,
        height: AppSizes.thumbnail,
        child: CoverImage(imageUrl: item.heroImage),
      ),
    );
  }

  Widget _texts(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.title,
          // Tek satır: iki satıra taşan başlık listenin ritmini bozuyordu.
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: _titleSpacing),
        Text(
          item.preview,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.textTheme.bodyMedium?.copyWith(
            color: context.textSecondary,
            height: _descriptionLineHeight,
          ),
        ),
        if (item.formattedDate.isNotEmpty || item.isExpired) ...[
          const SizedBox(height: _titleSpacing),
          NewsMeta(item: item),
        ],
      ],
    );
  }
}
