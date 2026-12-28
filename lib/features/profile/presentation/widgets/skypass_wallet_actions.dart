import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sky_app/core/constants/app_colors.dart';
import 'package:sky_app/core/constants/app_icons.dart';
import 'package:sky_app/core/constants/app_paddings.dart';
import 'package:sky_app/core/constants/app_radiuses.dart';
import 'package:sky_app/core/constants/app_sizes.dart';
import 'package:sky_app/core/extensions/context_extensions.dart';
import 'package:sky_app/core/services/api_exception.dart';
import 'package:sky_app/core/widgets/settings_tile.dart';
import 'package:sky_app/core/widgets/tile_group.dart';
import 'package:sky_app/features/auth/presentation/providers/user_provider.dart';
import 'package:sky_app/features/profile/data/models/skypass_wallet.dart';
import 'package:sky_app/features/profile/data/services/skypass_wallet_service.dart';

/// Profilde mevcut cüzdanları ve çıkarılmış kartların iptalini sunar.
class SkyPassWalletActions extends StatefulWidget {
  const SkyPassWalletActions({super.key, required this.userId});

  final String userId;

  @override
  State<SkyPassWalletActions> createState() => _SkyPassWalletActionsState();
}

typedef _WalletOptions = ({
  Map<SkyPassWallet, SkyPassWalletStatus> status,
  Set<SkyPassWallet> installed,
});

class _SkyPassWalletActionsState extends State<SkyPassWalletActions> {
  late Future<_WalletOptions> _options;

  @override
  void initState() {
    super.initState();
    _options = _load();
  }

  Future<_WalletOptions> _load() async {
    final (status, installed) = await (
      SkyPassWalletService.status(),
      SkyPassWalletService.installedWallets(),
    ).wait;
    return (status: status, installed: installed);
  }

  Future<void> _open(_WalletOptions options) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: context.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadiuses.sheetBorderRadius,
      ),
      builder: (_) => _WalletSheet(userId: widget.userId, options: options),
    );
    if (mounted) setState(() => _options = _load());
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_WalletOptions>(
    future: _options,
    builder: (context, snapshot) {
      final options = snapshot.data;
      if (snapshot.connectionState != ConnectionState.done || options == null) {
        return const SizedBox.shrink();
      }
      final canAdd = options.status.entries.any(
        (entry) =>
            entry.value.available && options.installed.contains(entry.key),
      );
      if (!canAdd && !options.status.values.any((status) => status.issued)) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: AppPaddings.walletSection,
        child: TileGroup(
          children: [
            SettingsTile(
              icon: AppIcons.studentCard,
              iconColor: AppColors.purple,
              title: canAdd ? 'Cüzdana Ekle' : 'Cüzdan Kartlarını Yönet',
              onTap: () => _open(options),
            ),
          ],
        ),
      );
    },
  );
}

class _WalletSheet extends StatefulWidget {
  const _WalletSheet({required this.userId, required this.options});

  final String userId;
  final _WalletOptions options;

  @override
  State<_WalletSheet> createState() => _WalletSheetState();
}

class _WalletSheetState extends State<_WalletSheet> {
  late var _status = widget.options.status;
  bool _busy = false;
  String? _message;

  bool _isCurrentUser() =>
      mounted && context.read<UserProvider>().user?.id == widget.userId;

  Future<void> _confirmRevoke(SkyPassWallet wallet) async {
    if (_busy || !_isCurrentUser()) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${wallet.label} kartını iptal et?'),
        content: const Text(
          'Bu cüzdan kartı kapıda çalışmayı durdurur. SkyApp’teki QR’ını kullanmaya devam edebilirsin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kartı İptal Et'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _run(
        () => SkyPassWalletService.revoke(wallet),
        successMessage: '${wallet.label} kartı iptal edildi.',
      );
    }
  }

  Future<void> _run(
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    if (_busy || !_isCurrentUser()) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    String? message;
    try {
      await action();
      message = successMessage;
    } on ApiException catch (error) {
      message = switch (error.statusCode) {
        409 => 'Kartın durumu değişti. Tekrar dene.',
        429 => 'Çok fazla istek gönderildi. Biraz bekleyip tekrar dene.',
        502 || 503 => 'Cüzdan şu anda yanıt vermiyor. Daha sonra tekrar dene.',
        _ => error.userMessage,
      };
    } catch (_) {
      message = 'Cüzdan açılmadı. Tekrar dene veya SkyPass QR’ını kullan.';
    }
    if (!_isCurrentUser()) return;
    try {
      final status = await SkyPassWalletService.status();
      if (!_isCurrentUser()) return;
      _status = status;
    } catch (_) {
      message ??= 'Kartın durumu alınamadı. Bu ekranı kapatıp tekrar aç.';
    }
    if (!_isCurrentUser()) return;
    setState(() {
      _busy = false;
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isCurrentUser =
        context.watch<UserProvider>().user?.id == widget.userId;
    final actions = isCurrentUser ? _actions() : <Widget>[];
    return PopScope(
      canPop: !_busy || !isCurrentUser,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: AppPaddings.mainPaddingAll,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'SkyPass Cüzdan Kartları',
                style: context.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSizes.bigSpace),
              if (_busy && isCurrentUser)
                const LinearProgressIndicator(
                  semanticsLabel: 'Cüzdan işlemi sürüyor',
                )
              else if (actions.isNotEmpty)
                TileGroup(children: actions)
              else
                const Text('Yönetebileceğin bir cüzdan kartı yok.'),
              if (isCurrentUser && _message != null)
                Padding(
                  padding: AppPaddings.walletSection,
                  child: Semantics(liveRegion: true, child: Text(_message!)),
                ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: _busy && isCurrentUser
                      ? null
                      : () => Navigator.pop(context),
                  child: const Text('Kapat'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _actions() => [
    for (final entry in _status.entries) ...[
      if (entry.value.available && widget.options.installed.contains(entry.key))
        SettingsTile(
          icon: AppIcons.studentCard,
          iconColor: AppColors.purple,
          title: '${entry.key.label}’a Ekle',
          trailingIcon: AppIcons.externalLink,
          onTap: () => _run(
            () =>
                SkyPassWalletService.add(entry.key, canPresent: _isCurrentUser),
          ),
        ),
      if (entry.value.issued)
        SettingsTile(
          icon: AppIcons.delete,
          iconColor: AppColors.red,
          title: '${entry.key.label} Kartını İptal Et',
          onTap: () => _confirmRevoke(entry.key),
        ),
    ],
  ];
}
