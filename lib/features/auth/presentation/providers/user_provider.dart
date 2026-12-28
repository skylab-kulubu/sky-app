import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sky_app/core/services/api_client.dart';
import 'package:sky_app/core/services/handoff_service.dart';
import 'package:sky_app/features/auth/data/models/user.dart';
import 'package:sky_app/features/auth/data/services/auth_service.dart';

/// Oturumun durumu. `user != null` yetmiyordu: "oturum yok" ile "sunucuya
/// ulaşılamadı" ayrılmazsa çevrimdışı açılan uygulama girişe atıyordu.
enum AuthStatus {
  /// İlk oturum kontrolü sürüyor.
  loading,

  authenticated,

  /// Oturum yok ya da kesin olarak geçersiz.
  unauthenticated,

  /// Oturum bilinmiyor: sunucuya ulaşılamadı. Kayıtlı oturum korunuyor.
  offline,
}

class UserProvider extends ChangeNotifier {
  UserProvider() {
    ApiClient.instance.onSessionExpired = _onSessionExpired;
  }

  final AuthService _authService = AuthService();
  User? _user;
  AuthStatus _status = AuthStatus.loading;

  User? get user => _user;
  AuthStatus get status => _status;

  bool get isInitialized => _status != AuthStatus.loading;

  Future<bool> login() async {
    final success = await _authService.login();

    // Web'de tarayıcı Keycloak'a gidiyor; oturum `handleWebAuth` ile geri
    // dönüşte kuruluyor, burada kurulacak bir şey yok.
    if (success && !kIsWeb) {
      _user = await _authService.getUser();
      _status = _user == null
          ? AuthStatus.unauthenticated
          : AuthStatus.authenticated;
      notifyListeners();
    }

    return success;
  }

  /// Profili (`/v1/users/me`) yeniden okur; ör. öğrenci kartı eşlendikten
  /// sonra kartın durumu güncellensin diye. Oturum yoksa bir şey yapmıyor.
  Future<void> reloadProfile() async {
    final userId = _user?.id;
    if (userId == null) return;
    final refreshed = await _authService.getUser();
    // Yanıt gelene kadar çıkılmış ya da başka biri girmiş olabilir.
    if (refreshed == null || _user?.id != userId) return;
    _user = refreshed;
    notifyListeners();
  }

  Future<void> logout() async {
    await _authService.logout();
    await _dropUser();
  }

  void _onSessionExpired() {
    if (_user == null) return;
    unawaited(_dropUser());
  }

  /// Sitelerdeki oturum da siliniyor: sıradaki kullanıcı WebView'de öncekinin
  /// hesabını görmemeli (web handoff sözleşmesi 6).
  Future<void> _dropUser() async {
    await HandoffService.clearWebSession();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  /// Kayıtlı oturumu yenileyip kullanıcıyı kurar (splash ve "tekrar dene").
  Future<void> tryAutoLogin() async {
    _status = AuthStatus.loading;
    notifyListeners();

    await _applyOutcome(await _authService.refreshSession());
  }

  /// Kod reddedilirse (yer iminden açılmış eski bir `?code=`) kayıtlı oturum
  /// deneniyor; geçerli oturum yüzünden düşmesin.
  Future<void> handleWebAuth(String code) async {
    final outcome = await _authService.handleWebCallback(code);
    if (outcome != RefreshOutcome.success) return tryAutoLogin();
    await _applyOutcome(outcome);
  }

  /// Çevrimdışı takılan kullanıcı için çıkış: Keycloak'a gitmeden yerel oturumu
  /// silip girişe düşürür.
  Future<void> discardSession() async {
    await _authService.clearSession();
    await _dropUser();
  }

  Future<void> _applyOutcome(RefreshOutcome outcome) async {
    switch (outcome) {
      case RefreshOutcome.success:
        _user = await _authService.getUser();
        _status = _user == null
            ? AuthStatus.unauthenticated
            : AuthStatus.authenticated;
      case RefreshOutcome.unauthorized:
        _user = null;
        _status = AuthStatus.unauthenticated;
      case RefreshOutcome.networkFailure:
        // Oturum silinmedi; bağlantı gelince yeniden denenebilir.
        _user = null;
        _status = AuthStatus.offline;
    }

    notifyListeners();
  }
}
