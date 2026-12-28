import 'package:material_ui/material_ui.dart';
import 'package:sky_app/core/constants/app_icons.dart';
import 'package:sky_app/core/constants/app_radiuses.dart';
import 'package:sky_app/core/constants/app_sizes.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';
import 'package:sky_app/core/widgets/app_icon.dart';

/// AppBar'ın actions bölümünde duran sarmalayıcı.
///
/// Sayfa değiştiğinde [icons] listesinin uzunluğuna göre genişleyip daralır.
///
/// ```dart
/// AppBarActions(icons: [AppIcons.menu, AppIcons.notification])
/// ```
class AppBarActions extends StatelessWidget {
  const AppBarActions({
    super.key,
    required this.icons,
    this.onIconTap,
    this.backgroundColor,
    this.iconColor,
  });

  /// Soldan sağa çizilecek [AppIcons] adları.
  final List<String> icons;

  /// Hap'ın zemini ve ikon rengi. Temadan bağımsız bir zeminin üstünde
  /// duran sayfalar (etkinlik detayı) kendi renklerini veriyor; verilmezse
  /// tema renkleri kullanılıyor.
  final Color? backgroundColor;
  final Color? iconColor;

  /// Verilmezse dokunma görsel olarak çalışır ama bir şey yapmaz.
  final void Function(String icon)? onIconTap;

  /// Ekran okuyucu ve uzun basma için; ikonların yazısı yok.
  static const Map<String, String> _labels = {
    AppIcons.widget: 'Kulüp menüsü',
    AppIcons.bell: 'Bildirimler',
    AppIcons.search: 'Ara',
    AppIcons.close: 'Kapat',
    AppIcons.settings: 'Ayarlar',
    AppIcons.myTeam: 'Ekibime git',
    AppIcons.arrowBack: 'Geri',
    AppIcons.edit: 'Düzenle',
    AppIcons.share: 'Paylaş',
  };

  static const Duration _duration = Duration(milliseconds: 350);
  static const Curve _curve = Curves.easeOutCubic;
  static const double _buttonSize = 38;
  static const double _gap = AppSizes.smallSpace;
  static const double _inset = AppSizes.smallSpace;
  static const double _borderWidth = 1;

  /// Verilen ikon sayısı için kapsayıcının dış genişliği.
  ///
  /// `leading` slotunda kullanılırken [AppBar.leadingWidth] bu değerden
  /// türetilmeli; slot varsayılan genişliğinde kalırsa hap kırpılır.
  static double widthFor(int iconCount) {
    if (iconCount == 0) return 0;
    return iconCount * _buttonSize +
        (iconCount - 1) * _gap +
        (_inset + _borderWidth) * 2;
  }

  /// Dış genişlik; [widthFor] ile aynı sabitlerden türüyor. İkon yokken 0,
  /// yoksa boş bir hap görünürdü.
  double get _width => widthFor(icons.length);

  /// Hap'ın dış yüksekliği; yanına hizalanan öğeler (arama kutusu) aynı
  /// boyda dursun diye açık.
  static const double height = _buttonSize + (_inset + _borderWidth) * 2;

  /// Kenarlık yalnızca açık temada: hap beyaz zeminden zor ayrışıyor. Zemini
  /// dışarıdan verilen hap'ta çizgi yok; kontrastı sayfa kuruyor.
  Color _borderColor(BuildContext context) {
    // İkon yokken hap sıfır genişliğe iniyor ama kenarlık yine çiziliyor ve
    // yerinde ince dikey bir çizgi kalıyor.
    if (backgroundColor != null || icons.isEmpty) return Colors.transparent;
    return themeBorderColor(context);
  }

  /// Tema zeminindeki hap'ın kenarlığı; yanındaki öğeler (arama kutusu) aynı
  /// çizgiyi kullansın diye açık.
  static Color themeBorderColor(BuildContext context) {
    if (context.theme.brightness == Brightness.dark) return Colors.transparent;
    return context.dividerColor;
  }

  static const double borderWidth = _borderWidth;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: _duration,
      curve: _curve,
      width: _width,
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor ?? context.tileColor,
        borderRadius: AppRadiuses.stadiumBorderRadius,
        // Kenarlık kaldırılmıyor, saydamlaştırılıyor: genişliği hap'ın
        // ölçüsüne dahil ve [widthFor] o hesaba dayanıyor.
        border: Border.all(color: _borderColor(context), width: _borderWidth),
      ),
      child: ClipRRect(
        borderRadius: AppRadiuses.stadiumBorderRadius,
        // Genişleme sırasında yeni ikon, kapsayıcı henüz dar iken eklenir.
        // OverflowBox taşma hatasını engelliyor; sağa hizalı olduğu için
        // sağdaki ikon yerinde kalıp yenisi soldan açılıyor.
        child: OverflowBox(
          maxWidth: double.infinity,
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.all(_inset),
            child: _row(context),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < icons.length; i++) ...[
          if (i > 0) const SizedBox(width: _gap),
          _button(context, icons[i]),
        ],
      ],
    );
  }

  Widget _button(BuildContext context, String icon) {
    return SizedBox(
      width: _buttonSize,
      height: _buttonSize,
      child: IconButton(
        onPressed: () => onIconTap?.call(icon),
        tooltip: _labels[icon],
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(
          width: _buttonSize,
          height: _buttonSize,
        ),
        // Tema varsayılanı `padded`; butonu 48x48 yerleştirip her iki yanına
        // görünmez dolgu ekliyor.
        style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: AppIcon(
          icon,
          size: AppSizes.iconMedium,
          color: iconColor ?? context.textPrimary,
        ),
      ),
    );
  }
}
