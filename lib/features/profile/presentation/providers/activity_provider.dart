import 'dart:developer';

import 'package:material_ui/material_ui.dart';
import 'package:sky_app/core/services/api_exception.dart';
import 'package:sky_app/features/profile/data/models/activity.dart';
import 'package:sky_app/features/profile/data/services/activity_service.dart';

class ActivityProvider extends ChangeNotifier {
  final ActivityService _service = ActivityService();

  List<Activity> _activities = [];
  bool _isLoading = false;
  ApiException? _error;

  /// Listenin sahibi; başka hesapla girilince öncekinin listesi görünmesin.
  String? _loadedUserId;

  List<Activity> get activities => _activities;
  bool get isLoading => _isLoading;

  ApiException? get error => _error;

  /// Elde bu kullanıcının listesi yokken, ilk yükleme sürüyor.
  bool isBusyFor(String userId) =>
      _loadedUserId != userId || (_isLoading && _activities.isEmpty);

  /// Elde yoksa yükler; sayfa her açılışta koşulsuz çağırabilsin diye idempotent.
  Future<void> ensureLoaded(String userId) async {
    if (_loadedUserId == userId && _error == null) return;
    await _load(userId);
  }

  /// Her durumda yeniden yükler ("tekrar dene").
  Future<void> refresh(String userId) => _load(userId);

  /// Çıkışta boşaltır; süren isteğin yanıtı da yok sayılıyor.
  void reset() {
    _loadedUserId = null;
    _activities = [];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }

  Future<void> _load(String userId) async {
    if (_isLoading && _loadedUserId == userId) return;

    if (_loadedUserId != userId) _activities = [];
    _loadedUserId = userId;
    _isLoading = true;
    _error = null;
    notifyListeners();

    List<Activity> activities = [];
    ApiException? error;
    try {
      activities = await _service.fetchMyActivities();
    } catch (e) {
      log('Aktiviteler yüklenemedi: $e');
      error = ApiException.from(e);
    }

    if (_loadedUserId != userId) return;
    _activities = activities;
    _error = error;
    _isLoading = false;
    notifyListeners();
  }
}
