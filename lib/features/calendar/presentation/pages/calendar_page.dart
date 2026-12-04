import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sky_app/core/constants/app_icons.dart';
import 'package:sky_app/core/constants/app_paddings.dart';
import 'package:sky_app/core/constants/app_sizes.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';
import 'package:sky_app/core/services/api_exception.dart';
import 'package:sky_app/core/widgets/app_icon.dart';
import 'package:sky_app/core/widgets/events_refresh_indicator.dart';
import 'package:sky_app/core/widgets/sky_button.dart';
import 'package:sky_app/features/calendar/data/models/event_model.dart';
import 'package:sky_app/features/calendar/presentation/providers/event_provider.dart';
import 'package:sky_app/features/calendar/presentation/widgets/event_card.dart';

part 'calendar_pagemodel.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends CalendarPagemodel {
  @override
  void initState() {
    super.initState();
    // Sayfa verisini kendisi istiyor; splash'teki çağrı yalnız ön yükleme (splash'i
    // atlayan girişlerde liste boş kalıyordu). Kare bitişi bekleniyor: yükleme
    // senkron `notifyListeners` ile başlıyor ve build sırasında hata veriyor.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<EventProvider>().ensureLoaded());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<EventProvider>(
      builder: (context, eventProvider, child) {
        return Scaffold(
          body: EventsRefreshIndicator(child: _body(context, eventProvider)),
        );
      },
    );
  }

  /// Sayfanın durumları; hepsi tek bir [EventsRefreshIndicator]'ın altında, yoksa
  /// durum değişince jest yarıda kesiliyor.
  Widget _body(BuildContext context, EventProvider eventProvider) {
    if (isBusy(eventProvider)) {
      return _scrollable(
        const Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    // "Etkinlik yok" bilgi, "yüklenemedi" tekrar denenebilir arıza. Elde liste
    // varken yenileme hatası SnackBar'a düşüyor.
    final error = eventProvider.error;
    if (error != null && eventProvider.events.isEmpty) {
      return _scrollable(_error(context, error, eventProvider.isLoading));
    }

    if (eventProvider.events.isEmpty) return _scrollable(_empty(context));

    final (:upcoming, :past) = eventProvider.searchedByTime;
    if (upcoming.isEmpty && past.isEmpty) {
      return _scrollable(_noResults(context));
    }

    return _list(upcoming, past);
  }

  /// Liste dışındaki durumları kaydırılabilir yapar; `Center` doğrudan verilirse
  /// liste boşken aşağı çekme başlamıyor.
  Widget _scrollable(Widget child) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
    );
  }

  Widget _error(BuildContext context, ApiException error, bool isRetrying) {
    return Center(
      child: Padding(
        padding: AppPaddings.mainPaddingAll,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              error.isConnectivityIssue ? AppIcons.wifiOff : AppIcons.warning,
              size: AppSizes.iconLarge,
              color: context.textTertiary,
            ),
            const SizedBox(height: AppSizes.bigSpace),
            Text(
              'Etkinlikler Yüklenemedi',
              style: context.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSizes.smallSpace),
            Text(
              error.userMessage,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.textTertiary,
              ),
            ),
            const SizedBox(height: AppSizes.largeSpace),
            SkyButton(
              text: 'Tekrar Dene',
              onPressed: onRetry,
              isLoading: isRetrying,
            ),
          ],
        ),
      ),
    );
  }

  /// Yaklaşanlar üstte, geçmişler kendi başlığının altında. Satırlar tek
  /// listede tembel kuruluyor; çok kapaklı listede hepsi birden kurulmasın.
  Widget _list(List<EventModel> upcoming, List<EventModel> past) {
    final rows = <Widget Function()>[
      for (final event in upcoming) () => _card(event),
      if (past.isNotEmpty) () => _pastHeader(isFirst: upcoming.isEmpty),
      for (final event in past) () => _card(event),
    ];

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppPaddings.mainPaddingAll,
      // Son kart yüzen navbar'ın altında kalmasın diye listeye bir öğe
      // fazla pay bırakılıyor.
      itemCount: rows.length + 1,
      itemBuilder: (context, index) {
        if (index == rows.length) {
          return const SizedBox(height: AppSizes.navBarClearance);
        }
        return rows[index]();
      },
    );
  }

  /// Ana sayfadaki bölüm başlıklarıyla ("Yaklaşan Etkinlikler") aynı stil.
  /// Üstteki kartın alt boşluğu da sayılınca bölümler arası 32 px.
  Widget _pastHeader({required bool isFirst}) {
    return Padding(
      padding: EdgeInsets.only(
        top: isFirst ? 0 : CalendarPagemodel._sectionGap,
        bottom: CalendarPagemodel._cardGap,
      ),
      child: Text(
        'Geçmiş Etkinlikler',
        style: context.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Kartın altındaki boşluk ayraç görevinde; başlık kendi boşluğunu taşıyor.
  Widget _card(EventModel event) {
    return Padding(
      key: Key(event.id),
      padding: const EdgeInsets.only(bottom: CalendarPagemodel._cardGap),
      child: EventCard(event: event),
    );
  }

  Widget _empty(BuildContext context) {
    return _message(
      context,
      icon: AppIcons.calendar,
      title: 'Etkinlik Yok',
      message: 'Yeni bir etkinlik açıldığında burada görünecek.',
    );
  }

  Widget _noResults(BuildContext context) {
    return _message(
      context,
      icon: AppIcons.search,
      title: 'Sonuç Yok',
      message: 'Aramana uyan bir etkinlik bulunamadı.',
    );
  }

  Widget _message(
    BuildContext context, {
    required String icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: AppPaddings.mainPaddingAll,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              icon,
              size: AppSizes.iconLarge,
              color: context.textTertiary,
            ),
            const SizedBox(height: AppSizes.bigSpace),
            Text(
              title,
              style: context.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSizes.smallSpace),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
