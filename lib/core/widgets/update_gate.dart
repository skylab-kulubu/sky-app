import 'dart:async';
import 'dart:developer';

import 'package:material_ui/material_ui.dart';
import 'package:sky_app/core/services/update_service.dart';
import 'package:sky_app/core/widgets/full_screen_notice.dart';
import 'package:url_launcher/url_launcher.dart';

/// Desteklenmeyen sürümde uygulamanın yerine "Güncelle" ekranı gösterir.
/// Açılışta bir kez soruluyor ve yanıt beklenmiyor; açılış yavaşlamasın.
class UpdateGate extends StatefulWidget {
  const UpdateGate({super.key, required this.child});

  final Widget child;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> {
  Uri? _storeUrl;

  @override
  void initState() {
    super.initState();
    unawaited(_check());
  }

  Future<void> _check() async {
    final url = await UpdateService.requiredUpdate();
    if (url != null && mounted) setState(() => _storeUrl = url);
  }

  @override
  Widget build(BuildContext context) {
    final url = _storeUrl;
    if (url == null) return widget.child;

    return FullScreenNotice(
      title: 'SkyApp’i güncelle',
      message:
          'Bu sürüm artık desteklenmiyor. Devam etmek için yeni sürümü '
          'yükle.',
      buttonText: 'Güncelle',
      onPressed: () => _openStore(url),
    );
  }

  Future<void> _openStore(Uri url) async {
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      log('Mağaza açılamadı: $e');
    }
  }
}
