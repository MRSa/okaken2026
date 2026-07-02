import 'package:flutter/foundation.dart';
import '../services/auth_service.dart';

/// 認証画面の状態
enum AuthStatus { unverified, verified }

class AuthBloc with ChangeNotifier {
  AuthStatus _status = AuthStatus.unverified;
  String? _errorMessage;

  /// 現在の認証状態
  AuthStatus get status => _status;

  /// エラーメッセージ（認証失敗時）
  String? get errorMessage => _errorMessage;

  /// 正しい認証コードを取得する
  String get correctAuthCode {
    return AuthService.getAuthCode();
  }

  /// 認証コードを検証する
  void verifyCode(String input) {
    if (input == correctAuthCode) {
      _status = AuthStatus.verified;
      _errorMessage = null;
      notifyListeners();
    } else {
      _status = AuthStatus.unverified;
      _errorMessage = '認証コードが一致しません';
      notifyListeners();
    }
  }

  /// 認証状態をリセットする（ログアウト時など）
  void reset() {
    _status = AuthStatus.unverified;
    _errorMessage = null;
    notifyListeners();
  }
}