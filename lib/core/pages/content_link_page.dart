import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:sky_app/core/constants/app_icons.dart';
import 'package:sky_app/core/services/api_exception.dart';
import 'package:sky_app/core/widgets/app_icon.dart';
import 'package:sky_app/core/widgets/page_message.dart';

/// Paylaşılan bağlantıyla (`/news/<slug>`, `/events/<id>`) açılan içeriği tek
/// kayıt ucundan yükleyip detayını gösterir. Link soğuk açılışta gelebildiği
/// için liste yüklenmesi beklenmiyor.
class ContentLinkPage<T> extends StatefulWidget {
  const ContentLinkPage({
    super.key,
    required this.load,
    required this.builder,
    required this.notFoundTitle,
  });

  final Future<T> Function() load;
  final Widget Function(T content) builder;

  /// Bulunamadığında başlık, ör. "Haber bulunamadı".
  final String notFoundTitle;

  @override
  State<ContentLinkPage<T>> createState() => _ContentLinkPageState<T>();
}

class _ContentLinkPageState<T> extends State<ContentLinkPage<T>> {
  T? _content;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final content = await widget.load();
      if (mounted) setState(() => _content = content);
    } catch (e) {
      if (mounted) setState(() => _error = ApiException.from(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = _content;
    if (content != null) return widget.builder(content);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const AppIcon(AppIcons.arrowBack),
          // Link doğrudan açıldıysa altta sekme sayfası var (rota iç içe);
          // yine de geri gidilemiyorsa ana sayfaya.
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
      ),
      body: _error == null
          ? const Center(child: CircularProgressIndicator.adaptive())
          : _message(_error!),
    );
  }

  Widget _message(ApiException error) {
    final notFound = error.type == ApiErrorType.notFound;

    return PageMessage(
      icon: notFound ? AppIcons.search : AppIcons.warning,
      title: notFound ? widget.notFoundTitle : 'Yüklenemedi',
      message: notFound
          ? 'Bağlantı hatalı ya da içerik kaldırılmış olabilir.'
          : error.userMessage,
      onRetry: notFound ? null : _load,
    );
  }
}
