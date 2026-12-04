import 'dart:developer';

import 'package:material_ui/material_ui.dart';
import 'package:sky_app/core/services/api_exception.dart';
import 'package:sky_app/features/home/data/models/news_capabilities.dart';
import 'package:sky_app/features/home/data/models/news_item.dart';
import 'package:sky_app/features/home/data/services/news_service.dart';

class NewsProvider extends ChangeNotifier {
  final NewsService _service = NewsService();

  List<NewsItem> _news = [];
  bool _isInitialized = false;
  bool _isLoading = false;
  ApiException? _error;
  Future<void>? _inFlight;

  List<NewsItem> get news => _news;
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  ApiException? get error => _error;

  NewsItem? itemBySlug(String slug) {
    for (final item in _news) {
      if (item.slug == slug) return item;
    }
    return null;
  }

  Future<void> ensureLoaded() async {
    if (_isInitialized) return;
    await _load();
  }

  Future<void> refresh() => _load();

  NewsCapabilities _capabilities = NewsCapabilities.none;

  /// Core'un haber yetkileri; "Haber Oluştur" ve düzenleme bunlara göre.
  NewsCapabilities get capabilities => _capabilities;

  /// Yetkileri core'dan okur (oturum açılınca). Okunamazsa yetki yok sayılıyor;
  /// asıl kararı her istekte core veriyor.
  Future<void> loadCapabilities() async {
    try {
      _capabilities = await _service.fetchCapabilities();
    } catch (e) {
      log('Haber yetkileri alınamadı: $e');
      _capabilities = NewsCapabilities.none;
    }
    notifyListeners();
  }

  Future<void> _load() => _inFlight ??= _run();

  Future<void> _run() async {
    _isLoading = true;
    notifyListeners();

    ApiException? error;
    try {
      _news = await _service.fetchNews();
    } on ApiException catch (e) {
      log('Haberler yüklenemedi: $e');
      error = e;
    } finally {
      _error = error;
      _isLoading = false;
      _isInitialized = true;
      _inFlight = null;
      notifyListeners();
    }
  }
}
