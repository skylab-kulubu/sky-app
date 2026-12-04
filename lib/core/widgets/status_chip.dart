import 'package:material_ui/material_ui.dart';
import 'package:sky_app/core/constants/app_paddings.dart';
import 'package:sky_app/core/constants/app_radiuses.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';

/// Kısa durum etiketi ("Taslak", "İptal", "Tarihi geçti"): rengin saydam
/// zemini üstünde aynı renkte yazı.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  /// Zemin: rengin bu kadar saydamı.
  static const double _tint = 0.14;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppPaddings.teamChip,
      decoration: BoxDecoration(
        color: color.withValues(alpha: _tint),
        borderRadius: AppRadiuses.stadiumBorderRadius,
      ),
      child: Text(
        label,
        style: context.textTheme.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
