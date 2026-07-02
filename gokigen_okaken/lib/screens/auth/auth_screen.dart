import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../blocs/auth_bloc.dart';

/// 認証コード入力画面
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthBloc>(
      builder: (context, authBloc, child) {
        // 認証済みなら即座に画面を閉じて親（HomeScreen）が遷移を処理する
        if (authBloc.status == AuthStatus.verified) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          });
          return const Scaffold(
            body: Center(child: Icon(Icons.check_circle, size: 80, color: Colors.green)),
          );
        }

        return Scaffold(
          backgroundColor: Colors.orange.shade50,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ロゴ/アイコン
                    Icon(Icons.lock_outline, size: 80, color: Colors.orange.shade600),
                    const SizedBox(height: 24),

                    // タイトル
                    Text(
                      '認証コード入力',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.orange.shade700),
                    ),
                    const SizedBox(height: 16),

                    // サブタイトル
                    Text(
                      '問題データ管理にアクセスするには認証コードが必要です',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 32),

                    // 入力フィールド
                    TextField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 24, letterSpacing: 8),
                      decoration: InputDecoration(
                        hintText: '****',
                        hintStyle: TextStyle(color: Colors.grey.shade300, fontSize: 24, letterSpacing: 8),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        errorText: authBloc.errorMessage,
                        filled: true,
                      ),
                      onSubmitted: (_) => _verify(),
                    ),
                    const SizedBox(height: 32),

                    // 認証ボタン
                    ElevatedButton.icon(
                      onPressed: _verify,
                      icon: Icon(Icons.lock_open, size: 24),
                      label: Text('認証する', style: TextStyle(fontSize: 18)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _verify() {
    final code = _codeController.text.trim();
    if (code.isNotEmpty) {
      context.read<AuthBloc>().verifyCode(code);
    }
  }
}