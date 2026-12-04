/// Core'daki bir haber kaydı (`GET /v1/news/{id}`), iş akışı için gerekenler.
/// İçerik CMS kaydından okunuyor; buradan yalnız sürüm ve durum alınıyor.
class CoreNews {
  const CoreNews({
    required this.id,
    required this.revision,
    required this.kind,
    this.pendingVersionId,
    this.pendingState,
    this.canWrite = false,
    this.canApprove = false,
  });

  final String id;

  /// Kaydın sürümü; yazarken `If-Match` olarak gidiyor (eskiyse 412).
  final int revision;

  final String kind;

  /// Karar bekleyen sürüm; YK onayında `versionId`.
  final String? pendingVersionId;

  /// Bekleyen sürümün durumu: `leader_review` (ekip lideri), `in_review` (YK),
  /// `approved` (zamanı bekliyor).
  final String? pendingState;

  final bool canWrite;
  final bool canApprove;

  bool get awaitsLeader => pendingState == 'leader_review';
  bool get awaitsApproval => pendingState == 'in_review';

  factory CoreNews.fromJson(Map<String, dynamic> json) {
    final can = json['can'];
    final pending = json['pending'];
    return CoreNews(
      id: json['id'] as String? ?? '',
      revision: (json['revision'] as num?)?.toInt() ?? 0,
      kind: json['kind'] as String? ?? '',
      pendingVersionId: json['pendingVersionId'] as String?,
      pendingState: pending is Map<String, dynamic>
          ? pending['state'] as String?
          : json['pendingState'] as String?,
      canWrite: can is Map && can['write'] == true,
      canApprove: can is Map && can['approve'] == true,
    );
  }
}
