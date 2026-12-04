import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:sky_app/core/services/api_client.dart';
import 'package:sky_app/core/services/api_exception.dart';
import 'package:sky_app/core/services/core_api.dart';
import 'package:sky_app/features/home/data/models/core_news.dart';
import 'package:sky_app/features/home/data/models/news_capabilities.dart';
import 'package:sky_app/features/home/data/models/news_item.dart';

/// Haberler iki yerden: okuma SkyCMS `news` koleksiyonundan (girişsiz,
/// zarfsız; anahtar küçük harf), yazma core'un haber akışından (`/v1/news`).
/// CMS'e doğrudan yazma kapandı; core onaylanan sürümü CMS'e kendisi yazıyor.
class NewsService {
  final Dio _dio = ApiClient.instance.dio;

  static const String _path = '/api/cms/collections/news';
  static const int _pageLimit = 100;

  /// Uygulamayı hedefleyen haberler, en yeni yayın önce. `publishedAt`
  /// Instagram'dan aktarılanlarda gönderinin tarihi; `createdAt` aktarım
  /// günüydü ve sıra karışıyordu. Tanımsız parametre CMS'te 400 alıyor.
  Future<List<NewsItem>> fetchNews() async {
    final body = await _request(
      () => _dio.get<dynamic>(
        _path,
        queryParameters: {'limit': _pageLimit, 'sort': 'publishedAt:desc'},
      ),
    );
    final items = body['items'];
    if (items is! List) {
      throw const ApiException(
        ApiErrorType.server,
        message: 'Yanıtta haber listesi yok',
      );
    }
    return items
        .whereType<Map<String, dynamic>>()
        .map(NewsItem.fromJson)
        .where(
          (item) =>
              item.slug.isNotEmpty &&
              item.title.isNotEmpty &&
              item.surfaces.contains(NewsItem.appSurface),
        )
        .toList(growable: false);
  }

  /// Tek haber (paylaşılan bağlantı). Yüzeyine bakılmıyor: bağlantıyla
  /// gelen açılsın.
  Future<NewsItem> fetchNewsItem(String slug) async {
    return NewsItem.fromJson(
      await _request(() => _dio.get<dynamic>('$_path/$slug')),
    );
  }

  /// Kullanıcının haber yetkileri. Akış kapalıysa ya da okunamazsa yetki yok.
  Future<NewsCapabilities> fetchCapabilities() async {
    final body = CoreApi.object(
      await CoreApi.get('/users/me/capabilities'),
      what: 'yetkiler',
    );
    final news = body['news'];
    return news is Map<String, dynamic>
        ? NewsCapabilities.fromJson(news)
        : NewsCapabilities.none;
  }

  Future<CoreNews> fetchCoreNews(String id) async =>
      _coreNews(await CoreApi.get('/news/$id'));

  /// Yeni haber ve ilk taslağı. [ownerTeamId] boşsa kulübün haberi (yalnız
  /// YK/ADMIN). Yüzeyler verilmiyor: core ekibin sitelerini, ana siteyi ve
  /// uygulamayı seçiyor; duyurunun bitişi 30 gün sonrası.
  Future<CoreNews> createNews({
    required String kind,
    required String? ownerTeamId,
    required Map<String, dynamic> content,
  }) async {
    return _coreNews(
      await CoreApi.post(
        '/news',
        body: {'kind': kind, 'ownerTeamId': ?ownerTeamId, ...content},
      ),
    );
  }

  /// Taslağa JSON merge patch: gönderilmeyen alan korunuyor, `null` siliyor.
  /// Yayındaki haberde yeni bir taslak başlatıyor; canlı sürüm yerinde kalıyor.
  Future<CoreNews> patchDraft(CoreNews news, Map<String, dynamic> patch) async {
    return _coreNews(
      await CoreApi.patch(
        '/news/${news.id}/draft',
        body: patch,
        headers: _ifMatch(news),
      ),
    );
  }

  /// Taslağı onaya gönderir: üyeninki ekip liderine, liderin ve YK'nınki
  /// YK'ya.
  Future<CoreNews> submit(CoreNews news) async {
    return _coreNews(
      await CoreApi.post(
        '/news/${news.id}/submit',
        body: const <String, dynamic>{},
        headers: _ifMatch(news),
      ),
    );
  }

  /// YK onayı; zaman verilmediği için hemen yayına giriyor.
  Future<CoreNews> approve(CoreNews news) async {
    return _coreNews(
      await CoreApi.post(
        '/news/${news.id}/approve',
        body: {'versionId': news.pendingVersionId},
      ),
    );
  }

  static Map<String, String> _ifMatch(CoreNews news) => {
    'If-Match': '"${news.revision}"',
  };

  static CoreNews _coreNews(Object? body) =>
      CoreNews.fromJson(CoreApi.object(body, what: 'haber'));

  Future<Map<String, dynamic>> _request(
    Future<Response<dynamic>> Function() send,
  ) async {
    final Response<dynamic> response;
    try {
      response = await send();
    } catch (e) {
      throw ApiException.from(e);
    }

    dynamic body = response.data;
    if (body is String) {
      try {
        body = jsonDecode(body);
      } catch (_) {
        throw const ApiException(
          ApiErrorType.server,
          message: 'Yanıt çözümlenemedi',
        );
      }
    }
    if (body is! Map<String, dynamic>) {
      throw const ApiException(
        ApiErrorType.server,
        message: 'Beklenmeyen yanıt gövdesi',
      );
    }
    return body;
  }
}
