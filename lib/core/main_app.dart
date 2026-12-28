import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sky_app/core/router/router_manager.dart';
import 'package:sky_app/core/theme/theme.dart';
import 'package:sky_app/core/theme/theme_provider.dart';
import 'package:sky_app/core/widgets/update_gate.dart';
import 'package:sky_app/core/widgets/wide_screen_gate.dart';
import 'package:sky_app/features/auth/presentation/providers/user_provider.dart';
import 'package:sky_app/features/calendar/presentation/providers/event_provider.dart';
import 'package:sky_app/features/home/presentation/providers/news_provider.dart';
import 'package:sky_app/features/profile/data/services/skypass_service.dart';
import 'package:sky_app/features/profile/presentation/providers/activity_provider.dart';

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  late final RouterManager _routerManager;
  late final UserProvider _userProvider;

  bool _wasSignedIn = false;

  @override
  void initState() {
    super.initState();
    _userProvider = context.read<UserProvider>()..addListener(_onUserChanged);
    _routerManager = RouterManager(_userProvider);
  }

  @override
  void dispose() {
    _userProvider.removeListener(_onUserChanged);
    super.dispose();
  }

  /// Oturum kapanınca kullanıcıya özel veriler siliniyor; aynı cihazda giren
  /// başka biri öncekinin taslaklarını, yetkilerini ya da QR kodunu görmesin.
  void _onUserChanged() {
    final isSignedIn = _userProvider.user != null;
    if (_wasSignedIn && !isSignedIn) {
      context.read<EventProvider>().reset();
      context.read<ActivityProvider>().reset();
      context.read<NewsProvider>().resetCapabilities();
      SkyPassService.clear();
    }
    _wasSignedIn = isSignedIn;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      // Sistem bileşenleri (tarih/saat seçici, metin seçim menüsü) Türkçe.
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      title: 'SkyApp',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: context.watch<ThemeProvider>().themeMode,
      routerConfig: _routerManager.router,
      // AppBar'ı olan sayfalarda durum çubuğu stilini appBarTheme veriyor;
      // splash ve auth gibi AppBar'sız sayfalar için varsayılan buradan.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: _statusBarStyle(Theme.of(context).brightness),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxTextScale,
          child: UpdateGate(
            child: WideScreenGate(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
    );
  }

  /// Sistemin yazı boyutu buraya kadar izleniyor; daha büyüğünde sabit boylu
  /// satır ve kartlar taşıyor.
  static const double _maxTextScale = 1.3;

  SystemUiOverlayStyle _statusBarStyle(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
    );
  }
}
