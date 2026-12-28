/// YTÜ öğrenci kartı: Mifare Classic 1K, ISO 14443-3A, 4 baytlık (8 HEX) UID.
class NfcCard {
  final String rawUid;

  const NfcCard({required this.rawUid});

  /// Turnike / veritabanı temiz HEX formatı (örn: `"225FC4C9"`).
  String get normalizedHex {
    return rawUid.replaceAll(RegExp(r'[^0-9a-fA-F]'), '').toUpperCase();
  }

  /// Okumadan kullanılabilir bir UID çıktı mı. Kartın gerçekten YTÜ kartı
  /// olduğu istemcide doğrulanamıyor: UID kimin olduğunu söylemiyor, ATQA/SAK
  /// yalnız Android'de dolu ve iOS Classic'i tanımıyor. Tek kontrol UID'nin
  /// okunabilmesi; `poll` çözemediğinde `id` `"unknown"` dönüyor ve
  /// [normalizedHex] onu boşaltıyor.
  bool get hasReadableUid => normalizedHex.isNotEmpty;
}
