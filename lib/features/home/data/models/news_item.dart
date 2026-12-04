import 'package:sky_app/core/extensions/date_time_extensions.dart';

/// SkyCMS'teki bir haber ya da duyuru (`news` koleksiyonu). Kaydı core'un
/// yayıncısı yazıyor (onaylanmış sürüm); uygulama burada yalnızca okuyor.
/// Slug ilk onayda sabitleniyor; haber bağlantıları bununla kuruluyor.
class NewsItem {
  const NewsItem({
    required this.slug,
    required this.title,
    required this.summary,
    required this.body,
    required this.heroImage,
    required this.tags,
    required this.author,
    this.heroAlt = '',
    this.kind = kindNews,
    this.publishedAt,
    this.expiresAt,
    this.surfaces = const [],
    this.coreId = '',
  });

  static const String kindNews = 'haber';
  static const String kindAnnouncement = 'duyuru';

  /// Uygulamanın yüzey anahtarı; kayıt yalnız bu yüzeyi hedefliyorsa
  /// listeleniyor.
  static const String appSurface = 'uygulama';

  final String slug;
  final String title;
  final String summary;

  /// Core'un temizlediği HTML. Gösterirken [bodyText] kullanılmalı.
  final String body;

  final String heroImage;

  /// Kapağın alternatif metni (ekran okuyucu).
  final String heroAlt;

  final List<String> tags;

  /// Sahip ekibin adı, kulübün kendi haberinde "SKY LAB".
  final String author;

  /// `haber` ya da `duyuru`.
  final String kind;

  /// Yayın tarihi; Instagram'dan aktarılanlarda gönderinin tarihi.
  final DateTime? publishedAt;

  /// Duyurunun bitişi; geçince kayıt listede kalıyor, rozetle işaretleniyor.
  final DateTime? expiresAt;

  /// Hedeflenen yüzeyler (`ana-site`, `uygulama` …).
  final List<String> surfaces;

  /// Core'daki haberin kimliği; düzenleme bununla açılıyor. Eski CMS
  /// kayıtlarında boş.
  final String coreId;

  bool get isAnnouncement => kind == kindAnnouncement;

  /// Bitişi geçmiş duyuru.
  bool get isExpired {
    final end = expiresAt;
    return isAnnouncement && end != null && end.isBefore(DateTime.now());
  }

  /// Listede ve detayda gösterilen tarih; yayın tarihi yoksa boş.
  String get formattedDate => publishedAt?.displayDate ?? '';

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? const {};
    return NewsItem(
      slug: json['slug'] as String? ?? '',
      title: _text(data['title']),
      summary: _text(data['summary']),
      body: data['body'] as String? ?? '',
      heroImage: _text(data['heroImage']),
      heroAlt: _text(data['heroAlt']),
      tags: _strings(data['tags']),
      author: _text(data['author']),
      kind: data['kind'] == kindAnnouncement ? kindAnnouncement : kindNews,
      publishedAt: ApiDateTime.parse(data['publishedAt'] as String?),
      expiresAt: ApiDateTime.parse(data['expiresAt'] as String?),
      surfaces: _strings(data['surfaces']),
      coreId: _text(data['coreId']),
    );
  }

  static String _text(Object? value) => value is String ? value.trim() : '';

  static List<String> _strings(Object? value) {
    if (value is! List) return const [];
    return value
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  /// Metnin etiketlerden ayıklanmış hâli; paragraf sonları korunuyor.
  String get bodyText => htmlToText(body);

  /// Listede başlığın altındaki kısa metin: özet varsa o, yoksa metnin başı.
  String get preview => summary.isNotEmpty ? summary : bodyText;

  /// HTML'i düz metne çevirir; paragraf ve satır sonları korunuyor.
  static String htmlToText(String html) {
    if (html.trim().isEmpty) return '';
    return html
        // Paragraf boş satır, satır sonu tek satır: [textToHtml] ile gidiş
        // dönüş aynı metni veriyor.
        .replaceAll(
          RegExp(r'</p>|</h[23]>|</blockquote>', caseSensitive: false),
          '\n\n',
        )
        .replaceAll(RegExp(r'<br\s*/?>|</li>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  /// Düz metni core'un kabul ettiği HTML'e çevirir: boş satırla ayrılan
  /// bloklar paragraf, tek satır sonları `<br>`.
  static String textToHtml(String text) {
    String escape(String value) => value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');

    return text
        .trim()
        .split(RegExp(r'\n\s*\n'))
        .map((block) => block.trim())
        .where((block) => block.isNotEmpty)
        .map((block) => '<p>${block.split('\n').map(escape).join('<br>')}</p>')
        .join();
  }
}
