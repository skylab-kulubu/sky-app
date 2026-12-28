part of 'handoff_sheet.dart';

abstract class HandoffSheetmodel extends State<HandoffSheet> {
  final HandoffService _service = HandoffService();

  HandoffTarget get target => widget.target;

  WebViewController? controller;
  bool isLoading = true;
  ApiException? error;

  /// Hata ekranında gösterilen açıklama; devir reddedilirse sebebini de
  /// yazıyor, Yusuf'a iletmek kolay olsun diye.
  String? errorDetail;

  /// WebView'in geri gidebileceği bir sayfa var mı; sistem geri tuşu buna
  /// göre sayfayı kapatıyor ya da geçmişte geziniyor.
  bool canGoBack = false;

  /// Kullanıcı sitede adını ya da kulüp profilini değiştirmiş olabilir;
  /// sheet kapanırken profil yeniden okunuyor.
  bool _profileNeedsReload = false;
  late final UserProvider _userProvider;

  Brightness? _brightness;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _userProvider = context.read<UserProvider>();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_syncTheme()));
    if (!kIsWeb) _open();
  }

  /// Profil burada yenileniyor: sheet çarpının dışında sürüklenerek ve geri
  /// tuşuyla da kapanıyor. Kullanıcı oturumlarını kapattıysa bu çağrı oturumu
  /// düşürüyor.
  @override
  void dispose() {
    _lifecycle.dispose();
    if (_profileNeedsReload) unawaited(_userProvider.reloadProfile());
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    final changed = _brightness != null && _brightness != brightness;
    _brightness = brightness;
    if (changed) unawaited(_syncTheme());
  }

  /// Hesap Merkezi'ne uygulamanın temasını bildirir (account-center
  /// `docs/web-handoff.md`). WebView belge başında betik çalıştıramadığı için
  /// her sayfa yüklendiğinde, yükleme ekranı kalkmadan önce çağrılıyor. Giriş
  /// sayfasına gönderilmiyor.
  Future<void> _syncTheme() async {
    if (target != HandoffTarget.accountCenter) return;
    try {
      final url = Uri.tryParse(await controller?.currentUrl() ?? '');
      if (url == null || url.origin != target.origin) return;
      if (url.path == '/login') return;
      final theme = _brightness == Brightness.dark ? 'dark' : 'light';
      await controller?.runJavaScript(
        'window.__SKYAPP_THEME__ = "$theme";'
        'window.dispatchEvent(new Event("skyapp:themechange"));',
      );
    } catch (e) {
      log('Tema Hesap Merkezi\'ne iletilemedi: $e');
    }
  }

  Future<void> _open() async {
    setState(() {
      isLoading = true;
      error = null;
      errorDetail = null;
      controller = null;
      canGoBack = false;
    });

    final Handoff handoff;
    try {
      handoff = await _service.start(target, path: widget.path);
    } catch (e) {
      final failure = ApiException.from(e);
      log('Devir bağlantısı alınamadı: $failure');
      _fail(failure);
      return;
    }
    if (!mounted) return;

    final created = WebViewController();
    // "Tekrar Dene"den sonra eski sayfanın geç gelen olayları yok sayılıyor.
    bool isCurrent() => mounted && identical(controller, created);

    created
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(context.backgroundColor)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          onUrlChange: (change) {
            if (isCurrent()) _onUrlChange(change.url);
          },
          onPageFinished: (_) {
            if (isCurrent()) unawaited(_onPageFinished(created));
          },
          onWebResourceError: (failure) {
            if (isCurrent()) _onWebResourceError(failure);
          },
        ),
      );
    setState(() => controller = created);

    // Kanıt başlığı yalnız bu ilk istekte gidiyor; sonraki yönlendirmelere
    // eklenmiyor. Kod tek kullanımlık ve 45 saniye geçerli, o yüzden her
    // açılışta yenisi alınıyor; adres ve kanıt saklanmıyor.
    unawaited(
      created.loadRequest(Uri.parse(handoff.url), headers: handoff.headers),
    );
  }

  /// WebView bırakılıyor; geri tuşu hata ekranında sheet'i kapatsın.
  void _fail(ApiException failure, {String? detail}) {
    if (!mounted) return;
    setState(() {
      error = failure;
      errorDetail = detail;
      isLoading = false;
      controller = null;
      canGoBack = false;
    });
  }

  static const Set<String> _externalSchemes = {
    'https',
    'http',
    'mailto',
    'tel',
  };

  /// Akış `my.` → `e.` → (gerekirse) Microsoft → `my.` zincirinde geziyor;
  /// bu adresler engellenmemeli. Dışarı çıkan bağlantılar (KVKK metni gibi)
  /// sistem tarayıcısında açılıyor.
  FutureOr<NavigationDecision> _onNavigationRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;

    if (uri.isScheme('https') &&
        HandoffService.allowedHostsFor(target).contains(uri.host)) {
      return NavigationDecision.navigate;
    }

    // Alt kaynaklar (yazı tipi, görsel) serbest; yalnız üst seviye gezinme
    // dışarı taşınıyor.
    if (!request.isMainFrame) return NavigationDecision.navigate;

    unawaited(_openExternally(uri));
    return NavigationDecision.prevent;
  }

  Future<void> _openExternally(Uri uri) async {
    if (!_externalSchemes.contains(uri.scheme)) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      log('Bağlantı açılamadı: $e');
    }
  }

  /// Devir başarısız olunca WebView hata sayfasına ya da Hesap Merkezi'nin giriş
  /// ekranına düşüyor; çıkmaz yerine kendi hata ekranımız ve yeniden dene.
  void _onUrlChange(String? url) {
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri == null) return;

    final String reason;
    if (uri.path == HandoffService.failedPath) {
      reason = uri.queryParameters['reason'] ?? 'unavailable';
    } else if (uri.host == Uri.parse(target.origin).host &&
        uri.path == '/login') {
      reason = uri.queryParameters['error'] ?? 'unavailable';
    } else {
      return;
    }

    log('Devir reddedildi: $reason');
    _fail(
      const ApiException(ApiErrorType.server, message: 'Devir reddedildi'),
      detail:
          '${HandoffService.failureMessage(reason)} '
          'Tekrar denemek yeni bir bağlantı alır.',
    );
  }

  Future<void> _onPageFinished(WebViewController page) async {
    _profileNeedsReload = true;
    await _syncTheme();
    final history = await page.canGoBack();
    if (!mounted || !identical(controller, page)) return;
    setState(() {
      isLoading = false;
      canGoBack = history;
    });
  }

  void _onWebResourceError(WebResourceError failure) {
    // Alt kaynak hataları sayfayı bozmuyor; yalnız ana çerçeve önemli.
    if (failure.isForMainFrame == false) return;
    log(
      'Hesap Merkezi yüklenemedi: ${failure.errorCode} ${failure.description}',
    );
    _fail(
      const ApiException(ApiErrorType.network, message: 'Sayfa yüklenemedi'),
    );
  }

  void onRetry() => _open();

  /// Sistem geri tuşu: önce sayfa geçmişi, sonra sheet kapanır.
  Future<void> onBack() async {
    if (await controller?.canGoBack() ?? false) {
      await controller?.goBack();
      return;
    }
    onClose();
  }

  /// Soldaki çarpı: nerede olursa olsun sheet'i kapatıyor.
  void onClose() {
    if (mounted) Navigator.of(context).pop();
  }
}
