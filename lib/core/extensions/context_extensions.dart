import 'package:material_ui/material_ui.dart';

extension ThemeExtension on BuildContext {
  ThemeData get theme => Theme.of(this);

  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  TextTheme get textTheme => Theme.of(this).textTheme;
}

/// Temaya göre değişen renkler.
///
/// Marka ve vurgu renkleri (kırmızı, yeşil, lila ...) `AppColors` içinde
/// sabit kalır; zemin, metin ve ayraç gibi açık/koyu temada farklılaşan
/// her şey buradan okunur.
extension AppColorExtension on BuildContext {
  Color get backgroundColor => theme.scaffoldBackgroundColor;

  /// Kart, tile ve sheet zemini.
  Color get tileColor => colorScheme.surfaceContainer;

  /// Zeminden bir tık yükseltilmiş yüzey: buton, ikon dairesi, navbar.
  Color get elevatedColor => colorScheme.surfaceContainerHigh;

  /// Başlık ve gövde metni.
  Color get textPrimary => colorScheme.onSurface;

  /// Açıklama, etiket, ikincil metin.
  Color get textSecondary => colorScheme.onSurfaceVariant;

  /// En soluk metin ve ikonlar (trailing chevron gibi).
  Color get textTertiary => colorScheme.outline;

  Color get dividerColor => theme.dividerColor;

  /// Vurgu rengi; açık temada markanın koyu tonuna düşer.
  Color get accentColor => colorScheme.primary;

  /// [accentColor] zemini üzerindeki içerik. Vurgu temaya göre açık/koyu
  /// değiştiği için bu da değişiyor; iki temada beyaz kalan
  /// [AppColors.onAccent] yerine kullanılamaz.
  Color get onAccentColor => colorScheme.onPrimary;
}
