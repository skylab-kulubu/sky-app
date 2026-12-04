part of 'news_detail_page.dart';

abstract class NewsDetailPagemodel extends State<NewsDetailPage> {
  final ScrollController scrollController = ScrollController();

  /// Provider'daki güncel hâl; düzenleme kaydedilince sayfa yenileniyor.
  /// Yalnızca `build` içinde okunmalı (`watch`).
  NewsItem get item =>
      context.watch<NewsProvider>().itemBySlug(widget.item.slug) ?? widget.item;

  /// Olay işleyicilerinde okunacak güncel hâl.
  NewsItem get _latest =>
      context.read<NewsProvider>().itemBySlug(widget.item.slug) ?? widget.item;

  /// Core'a göre haber yazabilen ve kaydın core kimliği olan haberde.
  /// Haberin kendisine yetkisi düzenleme açılırken soruluyor.
  bool get canEdit =>
      item.coreId.isNotEmpty &&
      context.watch<NewsProvider>().capabilities.canWrite;

  bool _isOpeningEditor = false;

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  /// Core kaydını (sürüm, yetki) okuyup düzenlemeyi açar.
  Future<void> onEditPressed() async {
    if (_isOpeningEditor) return;
    _isOpeningEditor = true;
    final item = _latest;
    final messenger = ScaffoldMessenger.of(context);

    try {
      final core = await NewsService().fetchCoreNews(item.coreId);
      if (!mounted) return;
      if (!core.canWrite) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Bu haberi düzenleme yetkin yok.')),
        );
        return;
      }
      await NewsEditPage.open(context, item: item, core: core);
    } catch (e) {
      final error = ApiException.from(e);
      log('Haber düzenlemeye açılamadı: $error');
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (error.statusCode) {
            // Başka ekibin haberi core'da 404.
            403 || 404 => 'Bu haberi düzenleme yetkin yok.',
            _ => error.userMessage,
          }),
        ),
      );
    } finally {
      _isOpeningEditor = false;
    }
  }

  /// Haberi paylaşır: başlık ve uygulamada haberi açan bağlantı.
  Future<void> onSharePressed() async {
    final item = _latest;
    await SharePlus.instance.share(
      ShareParams(text: '${item.title}\n${LinksService.newsLink(item.slug)}'),
    );
  }
}
