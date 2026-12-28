import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:sky_app/core/constants/app_icons.dart';
import 'package:sky_app/core/constants/app_sizes.dart';
import 'package:sky_app/core/widgets/app_icon.dart';
import 'package:sky_app/core/widgets/events_refresh_indicator.dart';
import 'package:sky_app/features/calendar/presentation/providers/event_provider.dart';
import 'package:sky_app/features/home/presentation/widgets/upcoming_event_tile.dart';
import 'package:sky_app/core/constants/app_paddings.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';
import 'package:sky_app/features/auth/presentation/providers/user_provider.dart';
import 'package:sky_app/features/home/presentation/providers/news_provider.dart';
import 'package:sky_app/features/home/presentation/widgets/news_tile.dart';

part 'home_pagemodel.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends HomePagemodel {
  @override
  void initState() {
    super.initState();
    // Yaklaşan etkinlikler de aynı provider'dan; çağrı idempotent, Etkinlikler
    // sekmesiyle yarışması sorun değil.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<EventProvider>().ensureLoaded());
      unawaited(context.read<NewsProvider>().ensureLoaded());
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>().user;

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    return Scaffold(
      body: EventsRefreshIndicator(
        onRefresh: context.read<NewsProvider>().refresh,
        child: CustomScrollView(
          // İçerik ekranı doldurmasa da aşağı çekilebilsin.
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: AppPaddings.mainPaddingVertical,
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(child: _aboveNews(context)),
                  _newsList(),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSizes.navBarClearance),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _aboveNews(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: AppPaddings.mainPaddingHorizontal,
          child: _sectionHeader(
            context,
            'Yaklaşan Etkinlikler',
            onSeeAll: () => context.go('/calendar'),
          ),
        ),
        const SizedBox(height: HomePagemodel._titleSpacing),
        _upcomingEvents(context),
        const SizedBox(height: HomePagemodel._sectionSpacing),
        Padding(
          padding: AppPaddings.mainPaddingHorizontal,
          child: _sectionHeader(context, 'Haberler'),
        ),
        const SizedBox(height: HomePagemodel._titleSpacing),
      ],
    );
  }

  /// Satırlar görünmeye yakın kuruluyor; onlarca haberin görseli açılışta
  /// birden inmesin.
  Widget _newsList() {
    final provider = context.watch<NewsProvider>();

    if (!provider.isInitialized) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: AppPaddings.newsTile,
          child: Center(child: CircularProgressIndicator.adaptive()),
        ),
      );
    }

    final error = provider.error;
    if (error != null && provider.news.isEmpty) {
      return SliverToBoxAdapter(
        child: _sectionMessage(
          context,
          icon: error.isConnectivityIssue ? AppIcons.wifiOff : AppIcons.warning,
          title: 'Haberler Yüklenemedi',
          message: error.userMessage,
          onRetry: provider.refresh,
          isRetrying: provider.isLoading,
        ),
      );
    }

    if (provider.news.isEmpty) {
      return SliverToBoxAdapter(
        child: _sectionMessage(
          context,
          icon: AppIcons.announcement,
          title: 'Haber Yok',
          message: 'Kulüpten yeni haberler burada görünecek.',
        ),
      );
    }

    return SliverList.separated(
      itemCount: provider.news.length,
      separatorBuilder: (_, _) =>
          const SizedBox(height: HomePagemodel._newsItemGap),
      itemBuilder: (context, index) => NewsTile(item: provider.news[index]),
    );
  }

  Widget _upcomingEvents(BuildContext context) {
    final provider = context.watch<EventProvider>();

    // Hata yalnızca elde hiç etkinlik yokken gösteriliyor; liste doluyken
    // yenileme hatası SnackBar'a düşüyor (bkz. EventsRefreshIndicator).
    final error = provider.error;
    if (error != null && provider.events.isEmpty) {
      return _sectionMessage(
        context,
        icon: error.isConnectivityIssue ? AppIcons.wifiOff : AppIcons.warning,
        title: 'Etkinlikler Yüklenemedi',
        message: error.userMessage,
        onRetry: provider.refresh,
        isRetrying: provider.isLoading,
      );
    }

    final events = provider.upcomingEvents;

    if (events.isEmpty) {
      return _sectionMessage(
        context,
        icon: AppIcons.calendar,
        title: 'Yaklaşan Etkinlik Yok',
        message: 'Katılabileceğin etkinlikler burada görünecek.',
      );
    }

    final visible = events.take(HomePagemodel._maxUpcomingEvents).toList();

    return ListView.separated(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: visible.length,
      separatorBuilder: (_, _) =>
          const SizedBox(height: HomePagemodel._newsItemGap),
      itemBuilder: (context, index) => UpcomingEventTile(event: visible[index]),
    );
  }

  /// Bölümün boş ya da hata satırı; haber başlıklarıyla aynı hizada.
  Widget _sectionMessage(
    BuildContext context, {
    required String icon,
    required String title,
    required String message,
    VoidCallback? onRetry,
    bool isRetrying = false,
  }) {
    return Padding(
      padding: AppPaddings.newsTile,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: AppSizes.thumbnail,
            child: Center(
              child: AppIcon(
                icon,
                size: AppSizes.iconLarge,
                color: context.textTertiary,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.bigSpace),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSizes.smallSpace),
                Text(
                  message,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.textTertiary,
                    height: HomePagemodel._messageLineHeight,
                  ),
                ),
                if (onRetry != null) _retry(context, onRetry, isRetrying),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// İstek sürerken metnin yerini gösterge alıyor; satır yerinde kalıyor.
  Widget _retry(BuildContext context, VoidCallback onRetry, bool isRetrying) {
    if (isRetrying) {
      return const Padding(
        padding: AppPaddings.buttonInternalPadding,
        child: SizedBox(
          width: HomePagemodel._retrySpinner,
          height: HomePagemodel._retrySpinner,
          child: CircularProgressIndicator.adaptive(
            strokeWidth: HomePagemodel._retrySpinnerStroke,
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onRetry,
      child: Padding(
        padding: AppPaddings.buttonInternalPadding,
        child: Text(
          'Tekrar Dene',
          style: context.textTheme.bodyMedium?.copyWith(
            color: context.accentColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context,
    String title, {
    VoidCallback? onSeeAll,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: context.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (onSeeAll != null)
          GestureDetector(
            onTap: onSeeAll,
            child: Row(
              children: [
                Text(
                  'Tümünü Gör',
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(width: AppSizes.smallSpace),
                AppIcon(
                  AppIcons.chevronRight,
                  size: AppSizes.iconSmall,
                  color: context.textSecondary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
