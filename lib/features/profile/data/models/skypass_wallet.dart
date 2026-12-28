/// SkyPass'i kaydedebilen cüzdanlar ve API'deki adları.
enum SkyPassWallet {
  apple('Apple Wallet'),
  google('Google Wallet'),
  samsung('Samsung Wallet');

  const SkyPassWallet(this.label);

  final String label;
}

/// Cüzdanın sunucudaki durumu. `issued`, telefona kaydedildiği anlamına gelmez.
class SkyPassWalletStatus {
  const SkyPassWalletStatus({required this.available, required this.issued});

  factory SkyPassWalletStatus.fromJson(Object? json) => SkyPassWalletStatus(
    available: json is Map && json['available'] == true,
    issued: json is Map && json['issued'] == true,
  );

  final bool available;
  final bool issued;
}
