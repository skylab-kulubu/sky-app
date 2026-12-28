import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sky_app/features/calendar/data/services/door_service.dart';

void main() {
  test('dönen Wallet QR biçimini tanır', () {
    const code = 'SPW1:ABCDEFGHIJKLMNOPQRSTUVWXYZ:01234567';
    expect(DoorService.isWalletCode(' $code\n'), isTrue);
    expect(DoorService.isSkyPassToken(code), isFalse);
  });

  test('eksik veya geçersiz Wallet değerlerini kabul etmez', () {
    expect(DoorService.isWalletCode('SPW1:'), isFalse);
    expect(
      DoorService.isWalletCode('SPW1:ABCDEFGHIJKLMNOPQRSTUVWXYZ:0123456'),
      isFalse,
    );
    expect(
      DoorService.isWalletCode('SPW1:ABCDEFGHIJKLMNOPQRSTUVWXY1:01234567'),
      isFalse,
    );
  });

  test('uygulama içi SkyPass QR biçimini tanımaya devam eder', () {
    String encode(Map<String, String> json) =>
        base64Url.encode(utf8.encode(jsonEncode(json)));
    final header = encode({'alg': 'ES256'});
    final payload = encode({'sub': 'user-id'});
    final code = '$header.$payload.signature';
    expect(DoorService.isSkyPassToken(code), isTrue);
    expect(DoorService.isWalletCode(code), isFalse);
  });
}
