import 'package:sky_app/core/constants/app_colors.dart';
import 'package:sky_app/core/constants/app_icons.dart';
import 'package:sky_app/core/extensions/date_time_extensions.dart';
import 'package:sky_app/core/services/core_api.dart';
import 'package:sky_app/features/calendar/data/models/event_model.dart';
import 'package:sky_app/features/profile/data/models/activity.dart';
import 'package:sky_app/features/profile/data/models/feedback_link.dart';

/// Kullanıcının aktiviteleri. Ayrı bir geçmiş ucu yok; liste biletlerden
/// (`/v1/tickets/me`: kayıt, katılım, geri bildirim formları) ve kişinin
/// yarışmalarından (`/v1/competitions/me`) türetiliyor.
class ActivityService {
  /// Yeniden eskiye. İki istekten biri düşerse hata fırlatıyor; yarım liste
  /// "aktiviten bu kadar" gibi okunurdu.
  Future<List<Activity>> fetchMyActivities() async {
    final results = await Future.wait([
      CoreApi.get('/tickets/me'),
      CoreApi.get('/competitions/me'),
    ]);

    final activities = <Activity>[
      ...CoreApi.list(
        results[0],
        what: 'bilet listesi',
      ).map(_fromTicket).nonNulls,
      ...CoreApi.list(
        results[1],
        what: 'yarışma listesi',
      ).map(_fromCompetition).nonNulls,
    ]..sort((a, b) => b.dateTime.compareTo(a.dateTime));

    return activities;
  }

  /// Bilette kayıt tarihi yok; kayıt etkinliğin başlangıcıyla, katılım okutmanın
  /// zamanıyla listeleniyor.
  Activity? _fromTicket(Map<String, dynamic> json) {
    final event = _event(json['event']);
    if (event == null) return null;

    final checkInTimes =
        (json['checkIns'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((checkIn) => ApiDateTime.parse('${checkIn['createdAt']}'))
            .nonNulls
            .toList()
          ..sort();

    if (checkInTimes.isNotEmpty) {
      // Yoklama oturum (konuşma) başına alınıyor; hepsi tek satır.
      final sessions = checkInTimes.length;
      return Activity(
        title: event.name,
        description: sessions > 1
            ? 'Etkinlikte $sessions oturuma katıldın.'
            : 'Etkinliğe katıldın.',
        icon: AppIcons.checkCircle,
        color: AppColors.green,
        dateTime: checkInTimes.last,
        feedback: [
          for (final link in json['feedback'] as List<dynamic>? ?? const [])
            ?FeedbackLink.fromJson(link),
        ],
      );
    }

    final start = event.startDateTime;
    if (start == null) return null;

    return Activity(
      title: event.name,
      description: 'Etkinliğe kaydoldun.',
      icon: AppIcons.ticket,
      color: AppColors.orange,
      dateTime: start,
    );
  }

  Activity? _fromCompetition(Map<String, dynamic> json) {
    final event = _event(json['event']);
    final competition = json['competition'];
    if (event == null || competition is! Map<String, dynamic>) return null;

    final result = json['result'];
    final date =
        event.endDateTime ??
        event.startDateTime ??
        (result is Map ? ApiDateTime.parse('${result['publishedAt']}') : null);
    if (date == null) return null;

    return Activity(
      title: event.name,
      description: _competitionDescription(json, competition),
      icon: AppIcons.medal,
      color: AppColors.purple,
      dateTime: date,
    );
  }

  /// Bir etkinlikte birden çok yarışma olabildiği için yarışmanın adıyla
  /// başlıyor. Bilinmeyen durum kayıt gibi yazılıyor.
  String _competitionDescription(
    Map<String, dynamic> json,
    Map<String, dynamic> competition,
  ) {
    final entrant = json['entrant'];
    final team = entrant is Map ? entrant['teamName'] as String? ?? '' : '';
    final result = json['result'];
    final rank = result is Map ? result['rank'] : null;

    final text = switch (competition['status']) {
      'cancelled' => 'Yarışma iptal edildi.',
      _ when rank is int && team.isNotEmpty => '$team ile $rank. oldunuz.',
      _ when rank is int => '$rank. oldun.',
      'running' => 'Yarışma sürüyor.',
      'closed' => 'Yarışmaya katıldın.',
      _ => 'Yarışmacı olarak kaydoldun.',
    };
    final name = (competition['name'] as String? ?? '').trim();
    return name.isEmpty ? text : '$name: $text';
  }

  EventModel? _event(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final event = EventModel.fromJson(json);
    return event.name.isEmpty ? null : event;
  }
}
