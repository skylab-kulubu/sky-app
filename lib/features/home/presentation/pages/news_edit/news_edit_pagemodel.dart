part of 'news_edit_page.dart';

/// Haberi yayınlayan: bir ekip ya da kulübün kendisi ([id] `null`).
typedef NewsOwner = ({String? id, String label, bool isMember});

abstract class NewsEditPagemodel extends State<NewsEditPage> {
  /// Core'un sınırları; fazlası yazılamıyor.
  static const int titleLimit = 120;
  static const int summaryLimit = 280;

  /// Kulübün kendi haberinin imzası (core `ClubAuthor`).
  static const String _clubName = 'SKY LAB';

  /// Uygulamadan düzenlenen yayındaki haberin değişiklik notu; core yayında
  /// olan haberin yeni sürümünde not istiyor.
  static const String _changeNote = 'SkyApp üzerinden düzenlendi.';

  final NewsService _service = NewsService();
  final MediaService _media = MediaService();

  final TextEditingController titleController = TextEditingController();
  final TextEditingController summaryController = TextEditingController();
  final TextEditingController bodyController = TextEditingController();
  final TextEditingController altController = TextEditingController();
  final TextEditingController tagInputController = TextEditingController();

  List<String> tags = const [];

  XFile? image;

  String currentImageUrl = '';

  bool get hasImage => image != null || currentImageUrl.isNotEmpty;
  bool isSaving = false;

  bool get isEditing => widget.item != null;

  String kind = NewsItem.kindNews;
  bool get isAnnouncement => kind == NewsItem.kindAnnouncement;

  late final NewsCapabilities _capabilities;
  late final List<NewsOwner> ownerOptions;
  NewsOwner? _owner;

  /// Core'daki kayıt: düzenlemede baştan var, oluştururken ilk kayıttan
  /// sonra tutuluyor. Gönderim yarıda kalırsa ikinci deneme yeni haber
  /// açmıyor, bu taslağı güncelliyor.
  CoreNews? _news;

  /// Seçilen görsel bir kez yükleniyor; tekrar denemede aynı medya.
  ({String path, String id})? _uploaded;

  /// Düzenlemede metnin açılıştaki hâli. Değişmediyse gönderilmiyor:
  /// düz metne çevrilirken bağlantı ve kalın yazı gibi biçimler kayboluyor.
  String _initialBody = '';

  @override
  void initState() {
    super.initState();
    _capabilities = context.read<NewsProvider>().capabilities;
    ownerOptions = [
      if (_capabilities.canManage)
        (id: null, label: _clubName, isMember: false),
      for (final team in _capabilities.writableTeams)
        (id: team.id, label: team.name, isMember: !team.isLeader),
    ];
    _owner = ownerOptions.firstOrNull;
    _news = widget.core;

    final item = widget.item;
    if (item == null) return;

    kind = widget.core?.kind ?? item.kind;
    titleController.text = item.title;
    summaryController.text = item.summary;
    bodyController.text = item.bodyText;
    _initialBody = bodyController.text;
    currentImageUrl = item.heroImage;
    altController.text = item.heroAlt;
    tags = item.tags;
  }

  @override
  void dispose() {
    titleController.dispose();
    summaryController.dispose();
    bodyController.dispose();
    altController.dispose();
    tagInputController.dispose();
    super.dispose();
  }

  /// Tür ve yayınlayan yalnız taslak açılırken seçiliyor. Gönderim yarıda
  /// kaldıysa taslak core'da duruyor ve ikinci deneme bunları değiştirmiyor.
  bool get canChoosePublishOptions => !isEditing && _news == null;

  String get pageTitle => switch ((isEditing, isAnnouncement)) {
    (true, true) => 'Duyuruyu Düzenle',
    (true, false) => 'Haberi Düzenle',
    (false, true) => 'Duyuru Oluştur',
    (false, false) => 'Haber Oluştur',
  };

  String get ownerLabel => _owner?.label ?? 'Seç';

  String get submitLabel =>
      _capabilities.canApprove ? 'Yayınla' : 'Onaya Gönder';

  String get announcementHint =>
      'Duyuru yayınlandıktan 30 gün sonra yayından kalkar.';

  String get approvalHint {
    if (_capabilities.canApprove) {
      return isEditing
          ? 'Değişiklik onaylanıp hemen yayına girer.'
          : 'Onaylanıp hemen yayına girer; site ve uygulamada birkaç dakika '
                'içinde görünür.';
    }
    if (!isEditing && (_owner?.isMember ?? false)) {
      return 'Önce ekip liderinin, sonra YK\'nın onayına gider.';
    }
    return isEditing
        ? 'Değişiklik YK onaylayana kadar yayındaki hâli değişmez.'
        : 'YK onaylayınca yayına girer.';
  }

  /// Başlık, özet ve metin core'da zorunlu; görsel varsa açıklaması da.
  bool get canSubmit =>
      !isSaving &&
      (isEditing || _owner != null) &&
      titleController.text.trim().isNotEmpty &&
      summaryController.text.trim().isNotEmpty &&
      bodyController.text.trim().isNotEmpty &&
      (!hasImage || altController.text.trim().isNotEmpty);

  void onFormChanged() => setState(() {});

  void onTagsChanged(List<String> value) => setState(() => tags = value);

  Future<void> onChooseKind() async {
    const options = ['Haber', 'Duyuru'];
    final index = await EventOptionSheet.show(
      context,
      title: 'Tür',
      options: options,
      selectedIndex: isAnnouncement ? 1 : 0,
      icon: AppIcons.announcement,
      iconColor: AppColors.orange,
    );
    if (index == null || !mounted) return;
    setState(
      () => kind = index == 1 ? NewsItem.kindAnnouncement : NewsItem.kindNews,
    );
  }

  Future<void> onChooseOwner() async {
    if (ownerOptions.length <= 1) return;

    final selected = _owner;
    final index = await EventOptionSheet.show(
      context,
      title: 'Yayınlayan',
      options: [for (final owner in ownerOptions) owner.label],
      selectedIndex: selected == null ? null : ownerOptions.indexOf(selected),
      icon: AppIcons.users2,
      iconColor: AppColors.blue,
    );
    if (index == null || !mounted) return;
    setState(() => _owner = ownerOptions[index]);
  }

  Future<void> onPickImage() async {
    try {
      final picked = await MediaService.pickImage();
      if (picked == null || !mounted) return;
      setState(() => image = picked);
    } on PlatformException catch (e) {
      log('Görsel seçilemedi: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Galeriye erişilemedi. İzinleri kontrol et.'),
        ),
      );
    }
  }

  void onRemoveImage() => setState(() {
    image = null;
    currentImageUrl = '';
    altController.clear();
  });

  Future<void> onSubmit() async {
    setState(() => isSaving = true);
    final messenger = ScaffoldMessenger.of(context);

    CoreNews news;
    try {
      news = await _saveDraft();
      news = await _service.submit(news);
      _news = news;
    } catch (e) {
      final error = ApiException.from(e);
      log('Haber gönderilemedi: $error');
      if (!mounted) return;
      setState(() => isSaving = false);
      messenger.showSnackBar(SnackBar(content: Text(_message(error))));
      return;
    }

    var published = false;
    var approvalFailed = false;
    if (_capabilities.canApprove && news.awaitsApproval) {
      try {
        news = await _service.approve(news);
        published = true;
      } catch (e) {
        // Gönderim tamam. Core bazı kararları (haber e-postası gitsin mi gibi)
        // açıkça istiyor; onlar panelde.
        approvalFailed = true;
        log('Haber onaylanamadı: ${ApiException.from(e)}');
      }
    }
    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          approvalFailed
              ? 'Onaya gönderildi ama yayınlanamadı. Onayı panelden ver.'
              : _successMessage(news, published),
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  /// Taslağı yazar: ilk kez ise oluşturur, değilse günceller.
  Future<CoreNews> _saveDraft() async {
    final mediaId = await _uploadImage();
    final content = <String, dynamic>{
      'title': titleController.text.trim(),
      'summary': summaryController.text.trim(),
      'tags': SkyTagEditor.withPending(tags, tagInputController.text),
    };

    final current = _news;
    if (current == null) {
      final created = await _service.createNews(
        kind: kind,
        ownerTeamId: _owner?.id,
        content: {
          ...content,
          'body': NewsItem.textToHtml(bodyController.text),
          if (mediaId != null)
            'cover': {'mediaId': mediaId, 'alt': altController.text.trim()},
        },
      );
      return _news = created;
    }

    final patched = await _service.patchDraft(current, {
      ...content,
      if (!isEditing || bodyController.text != _initialBody)
        'body': NewsItem.textToHtml(bodyController.text),
      'cover': _coverPatch(mediaId),
      if (isEditing) 'changeNote': _changeNote,
    });
    return _news = patched;
  }

  /// Kapak değişikliği (merge patch): yeni görsel tümüyle, eldeki görselde
  /// yalnız açıklama, görsel yoksa `null` (siliniyor).
  Map<String, dynamic>? _coverPatch(String? mediaId) {
    final alt = altController.text.trim();
    if (mediaId != null) return {'mediaId': mediaId, 'alt': alt};
    if (currentImageUrl.isNotEmpty) return {'alt': alt};
    return null;
  }

  /// Seçilen görseli `news_image` olarak yükler; seçilmediyse `null`.
  Future<String?> _uploadImage() async {
    final picked = image;
    if (picked == null) return null;

    final uploaded = _uploaded;
    if (uploaded != null && uploaded.path == picked.path) return uploaded.id;

    final result = await _media.uploadImage(picked, purpose: 'news_image');
    _uploaded = (path: picked.path, id: result.id);
    return result.id;
  }

  String _successMessage(CoreNews news, bool published) {
    final noun = isAnnouncement ? 'Duyuru' : 'Haber';
    if (published) {
      return '$noun yayınlandı; birkaç dakika içinde listede görünür.';
    }
    if (news.awaitsLeader) return '$noun ekip liderinin onayına gönderildi.';
    if (news.awaitsApproval) return '$noun YK onayına gönderildi.';
    return 'Değişiklik kaydedildi.';
  }

  /// Core'un haber hata kodları (`problem+json` `code`); sunucunun `detail`'i
  /// gösterilmiyor. Görsel hataları [MediaService]'ten Türkçe geliyor.
  String _message(ApiException error) {
    final field = error.details['field'];
    return switch (error.code) {
      'news_alt_required' => 'Görsele bir açıklama yaz.',
      'news_incomplete' => 'Başlık, özet ve metin zorunlu.',
      'news_field_invalid' when field == 'tags' =>
        'En fazla 8 etiket eklenebilir.',
      'news_field_invalid' => 'Bazı alanlar geçersiz; kontrol et.',
      'news_body_too_large' => 'Metin çok uzun.',
      'news_media_invalid' => 'Görsel kullanılamadı. Başka bir görsel seç.',
      'news_not_writable' => 'Bu haberi yazma yetkin yok.',
      'news_member_authoring_off' =>
        'Bu ekipte haberleri yalnız liderler yazabiliyor.',
      'news_version_conflict' || 'news_version_changed' =>
        'Haber sen düzenlerken değiştirilmiş. Sayfayı kapatıp tekrar aç.',
      'news_archived' || 'news_trashed' => 'Bu haber artık düzenlenemiyor.',
      _ => switch (error.statusCode) {
        401 || 403 => 'Haber yazma yetkin yok.',
        404 => 'Haber bulunamadı.',
        _ => error.userMessage,
      },
    };
  }
}
