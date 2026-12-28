part of 'auth_page.dart';

abstract class AuthPagemodel extends State<AuthPage> {
  /// İstek sürerken buton kilitleniyor ve yerinde ilerleme göstergesi çiziyor.
  bool isLoading = false;

  Future<void> handleAuth() async {
    setState(() => isLoading = true);
    // Yönlendirme router'da: paylaşılan bağlantıyla gelindiyse ana sayfa
    // yerine oraya gidiliyor.
    await context.read<UserProvider>().login();
    if (mounted) setState(() => isLoading = false);
  }
}
