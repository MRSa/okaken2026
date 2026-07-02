import 'package:flutter_test/flutter_test.dart';
import '../lib/blocs/auth_bloc.dart';

void main() {
  group('AuthBloc', () {
    late AuthBloc bloc;

    setUp(() {
      bloc = AuthBloc();
    });

    test('初期状態は unverified である', () {
      expect(bloc.status, equals(AuthStatus.unverified));
    });

    test('正しい認証コードを入力すると verified になる', () {
      // デフォルトの認証コードで検証
      bloc.verifyCode('okaken1234');
      expect(bloc.status, equals(AuthStatus.verified));
      expect(bloc.errorMessage, isNull);
    });

    test('間違った認証コードを入力すると unverified のまま', () {
      bloc.verifyCode('wrong_code');
      expect(bloc.status, equals(AuthStatus.unverified));
      expect(bloc.errorMessage, isNotNull);
    });

    test('リセットで未認証に戻る', () {
      bloc.verifyCode('okaken1234');
      expect(bloc.status, equals(AuthStatus.verified));

      bloc.reset();
      expect(bloc.status, equals(AuthStatus.unverified));
      expect(bloc.errorMessage, isNull);
    });

    test('正しい認証コードを取得できる', () {
      final code = bloc.correctAuthCode;
      expect(code, isNotEmpty);
    });
  });
}