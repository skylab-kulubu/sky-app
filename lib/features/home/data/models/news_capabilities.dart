/// Haber yazılabilen bir ekip (core `writableTeams`).
class NewsTeam {
  const NewsTeam({required this.id, required this.name, required this.basis});

  /// Keycloak grup kimliği; haberin `ownerTeamId`'si.
  final String id;
  final String name;

  /// `leader` ya da `member`. Üyenin haberi önce ekip liderine gidiyor.
  final String basis;

  bool get isLeader => basis == 'leader';

  factory NewsTeam.fromJson(Map<String, dynamic> json) {
    final display = json['displayName'];
    final tr = display is Map ? display['tr'] : null;
    final code = json['code'] as String? ?? '';
    return NewsTeam(
      id: json['id'] as String? ?? '',
      name: tr is String && tr.trim().isNotEmpty ? tr.trim() : code,
      basis: json['basis'] as String? ?? '',
    );
  }
}

/// Core'un haber yetkileri (`GET /v1/users/me/capabilities` → `news`). Yalnız
/// ipucu: her isteği core yeniden karar veriyor.
class NewsCapabilities {
  const NewsCapabilities({
    this.enabled = false,
    this.writableTeams = const [],
    this.canApprove = false,
    this.canManage = false,
  });

  static const NewsCapabilities none = NewsCapabilities();

  /// Haber akışı core'da açık mı (`mode: on`).
  final bool enabled;

  final List<NewsTeam> writableTeams;

  /// YK/ADMIN: onaya gönderdiğini kendisi onaylayabiliyor.
  final bool canApprove;

  /// YK/ADMIN: her haberi, kulübün kendi haberini de yazabiliyor.
  final bool canManage;

  /// "Haber Oluştur" görünsün mü.
  bool get canWrite => enabled && (canManage || writableTeams.isNotEmpty);

  factory NewsCapabilities.fromJson(Map<String, dynamic> json) {
    final teams = json['writableTeams'];
    return NewsCapabilities(
      enabled: json['mode'] == 'on',
      writableTeams: teams is List
          ? teams
                .whereType<Map<String, dynamic>>()
                .map(NewsTeam.fromJson)
                .where((team) => team.id.isNotEmpty)
                .toList(growable: false)
          : const [],
      canApprove: json['canApprove'] == true,
      canManage: json['canManage'] == true,
    );
  }
}
