import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../blocs/game_bloc.dart';
import '../auth/auth_screen.dart';
import '../game/game_screen.dart';
import '../question_management/question_management_screen.dart';

/// タイトル画面（既存アプリの最初の画面）
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.orange.shade100,
              Colors.white,
              Colors.blue.shade50,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                // ヘッダー
                _buildHeader(context),

                const SizedBox(height: 20),

                // メインコンテンツ（ももたろキャラクター表示）
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.orange.shade200,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.orange.withOpacity(0.3),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.pets,
                          size: 100,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '桃太郎からの挑戦状',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange.shade800,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'ももたろクイズゲーム',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ボタン群
                _buildButtons(context),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.info_outline, color: Colors.orange.shade700),
            onPressed: () => _showAboutDialog(context),
            tooltip: 'アプリについて',
          ),
          TextButton.icon(
            icon: const Icon(Icons.language, size: 18),
            label: const Text('EN/JA'),
            onPressed: () {
              // ロケール切替ロジックは後で実装
            },
          ),
        ],
      ),
    );
  }

  Widget _buildButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          // ゲーム開始ボタン（大きな桃）
          GestureDetector(
            onTap: () => _startGame(context),
            child: Container(
              width: double.infinity,
              height: 60,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.orange.shade400, Colors.red.shade300],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.play_arrow, color: Colors.white, size: 28),
                    SizedBox(width: 12),
                    Text(
                      'スタート！',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 操作方法ボタン
          OutlinedButton.icon(
            icon: Icon(Icons.help_outline, color: Colors.orange.shade700),
            label: Text('操作方法', style: TextStyle(color: Colors.orange.shade700)),
            onPressed: () => _showInstructions(context),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.orange.shade300),
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 問題管理ボタン
          OutlinedButton.icon(
            icon: Icon(Icons.edit_note_outlined, color: Colors.blue.shade700),
            label: Text('問題データ管理', style: TextStyle(color: Colors.blue.shade700)),
            onPressed: () => _openQuestionManagement(context),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.blue.shade300),
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startGame(BuildContext context) async {
    final bloc = context.read<GameBloc>();

    // ゲーム準備（非同期で問題を読み込み → playing状態に遷移）
    await bloc.startGame();

    if (!context.mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const GameScreen()),
    );
  }

  void _showInstructions(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.orange),
            const SizedBox(width: 8),
            Text('操作方法'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildInstructionItem('1.', '画面に問題が表示されます。'),
              const SizedBox(height: 12),
              _buildInstructionItem('2.', '岡山で最も関係の深い言葉をえらんでね。'),
              const SizedBox(height: 12),
              _buildInstructionItem('3.', '25秒間でできるだけ多くの問題を解いて！'),
              const SizedBox(height: 12),
              _buildInstructionItem('4.', '全問題終了後、結果が表示されます。'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionItem(String number, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.orange.shade100,
          ),
          child: Center(
            child: Text(
              number,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.orange.shade800,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: '桃太郎からの挑戦状',
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.orange.shade200,
        ),
        child: Icon(Icons.pets, color: Colors.white),
      ),
      children: [
        Text('Gokigen Project'),
        Text('Web: https://github.com/MRSa/okaken2026'),
      ],
    );
  }

  Future<void> _openQuestionManagement(BuildContext context) async {
    // 認証画面を表示
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );

    // 問題管理画面へ遷移（認証後）
    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const QuestionManagementScreen()),
      );
    }
  }
}
