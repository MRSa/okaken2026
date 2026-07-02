import 'package:flutter_test/flutter_test.dart';
import '../lib/services/auth_service.dart';

void main() {
  group('AuthService', () {
    test('デフォルトの認証コードを返す', () {
      // 環境変数を設定しない場合、デフォルト値が返される
      final code = AuthService.getAuthCode();
      expect(code, equals(AuthService.defaultAuthCode));
    });

    test('デフォルトの認証コードは "okaken1234" である', () {
      expect(AuthService.defaultAuthCode, equals('okaken1234'));
    });

    test('環境変数名は "OKAKEN_AUTH_CODE" である', () {
      expect(AuthService.environmentVariableName, equals('OKAKEN_AUTH_CODE'));
    });
  });
}