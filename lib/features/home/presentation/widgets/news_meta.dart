import 'package:material_ui/material_ui.dart';
import 'package:sky_app/core/constants/app_sizes.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';
import 'package:sky_app/core/widgets/status_chip.dart';
import 'package:sky_app/features/home/data/models/news_item.dart';

/// Haberin tarihi ve süresi geçmiş duyurunun rozeti; liste satırında ve
/// detayda aynı.
class NewsMeta extends StatelessWidget {
  const NewsMeta({super.key, required this.item});

  final NewsItem item;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSizes.midSpace,
      runSpacing: AppSizes.smallSpace,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (item.formattedDate.isNotEmpty)
          Text(
            item.formattedDate,
            style: context.textTheme.labelMedium?.copyWith(
              color: context.textTertiary,
            ),
          ),
        // Soluk renk: bilgi veriyor, dikkat çekmiyor.
        if (item.isExpired)
          StatusChip(label: 'Tarihi geçti', color: context.textTertiary),
      ],
    );
  }
}
