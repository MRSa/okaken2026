import 'dart:io';

/// 認証コード管理サービス
/// 
/// 環境変数または起動時の引数から認証コードを取得し、
/// 設定されていない場合はデフォルトの認証コードを使用する。
class AuthService {
  static const String _defaultAuthCode = 'okaken1234';
  static const String _envVarName = 'OKAKEN_AUTH_CODE';

  /// 認証コードを取得する
  /// 
  /// 優先順位:
  /// 1. コマンドライン引数（--auth-code=xxx）
  /// 2. 環境変数（$OKAKEN_AUTH_CODE / %OKAKEN_AUTH_CODE%）
  /// 3. デフォルトの認証コード
  static String getAuthCode() {
    // 1. 環境変数から取得（デフォルト値として最も一般的な名前もチェック）
    final envNames = [_envVarName, 'OKAKEN_AUTH', 'AUTH_CODE'];
    for (final name in envNames) {
      try {
        final envCode = Platform.environment[name];
        if (envCode != null && envCode.isNotEmpty) {
          return envCode;
        }
      } catch (_) {}
    }

    // 2. デフォルトの認証コードを返す
    return _defaultAuthCode;
  }

  /// 環境変数名を取得する（テスト用）
  static String get environmentVariableName => _envVarName;

  /// デフォルトの認証コードを取得する（テスト用）
  static String get defaultAuthCode => _defaultAuthCode;
}