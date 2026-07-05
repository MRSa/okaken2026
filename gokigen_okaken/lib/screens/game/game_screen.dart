import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../blocs/game_bloc.dart';
import '../result/result_screen.dart';

/// ゲームプレイ画面（桃グリッド + タイマー）— もぐらたたきゲーム仕様
class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  Timer? _timer;
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _setupListener();
    });
  }

  void _setupListener() {
    if (_isListening) return;
    final bloc = context.read<GameBloc>();
    bloc.addListener(_onStatusChanged);
    _isListening = true;
    // Initial check on mount
    _updateTimerForStatus(bloc.status);

    // Add one-time listener for finished status to avoid timer race condition
    if (bloc.status == GameScreenStatus.finished) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_isListening && mounted) {
          _navigateToResultScreen(context);
        }
      });
    }
  }

  void _onStatusChanged() {
    if (!mounted) return;
    final bloc = context.read<GameBloc>();
    _updateTimerForStatus(bloc.status);

    // Navigate to ResultScreen when finished (one-time via post frame callback)
    if (bloc.status == GameScreenStatus.finished && !_hasNavigatedToResult) {
      _hasNavigatedToResult = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_isListening && mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ResultScreen()),
          );
        }
      });
    }
  }

  bool _hasNavigatedToResult = false;

  void _updateTimerForStatus(GameScreenStatus status) {
    _timer?.cancel();

    switch (status) {
      case GameScreenStatus.playing:
        // Start the countdown timer for playing state
        _startCountdownTimer();
        break;
      case GameScreenStatus.ready:
      case GameScreenStatus.go:
        // Start the update timer for READY/GO transitions
        _startUpdateTimer();
        break;
      case GameScreenStatus.idle:
      case GameScreenStatus.finished:
        // No timer needed
        break;
    }
  }

  void _startCountdownTimer() {
    if (_timer != null && _timer!.isActive) return; // Already running
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final bloc = context.read<GameBloc>();
      if (bloc.status == GameScreenStatus.playing) {
        bloc.advanceTimer();
      } else {
        timer.cancel();
      }
    });
  }

  void _startUpdateTimer() {
    if (_timer != null && _timer!.isActive) return; // Already running
    Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || !context.mounted) {
        timer.cancel();
        return;
      }
      final bloc = context.read<GameBloc>();
      bloc.updateTimers();

      // finished ステータスになったらタイマー停止（遷移は listener で行う）
      if (bloc.status == GameScreenStatus.finished) {
        timer.cancel();
      }
    });
  }

  void _navigateToResultScreen(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ResultScreen()),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<GameBloc>();

    switch (bloc.status) {
      case GameScreenStatus.idle:
        return const Center(child: CircularProgressIndicator());
      case GameScreenStatus.ready:
      case GameScreenStatus.go:
        return _buildReadyGoOverlay(bloc);
      case GameScreenStatus.playing:
        return _buildPlayingScreen(context, bloc);
      case GameScreenStatus.finished:
        // ResultScreen に遷移済みなので、フォールバックとして簡易画面を表示
        return _buildFinishedScreen(bloc);
    }
  }

  /// READY/GO オーバーレイ画面（「桃太郎」→「ゴ〜！」表示）— 元のAndroidアプリのMoleGameActivityと同様
  Widget _buildReadyGoOverlay(GameBloc bloc) {
    final isReady = bloc.status == GameScreenStatus.ready;

    return Scaffold(
      backgroundColor: Colors.orange.shade50,
      body: Center(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 500),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isReady) ...[
                  const SizedBox(height: 40),
                  ScaleTransition(
                    scale: Tween(begin: 0.5, end: 1.2).animate(CurvedAnimation(
                      parent: _createAnimation(),
                      curve: Curves.elasticOut,
                    )),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [Colors.orange.shade300, Colors.red.shade300]),
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.orange.withValues(alpha: 0.5), blurRadius: 20)],
                      ),
                      child: const Icon(Icons.pets, size: 120, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text('スタートするよ！', style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.orange.shade900)),
                ] else ...[
                  ScaleTransition(
                    scale: Tween(begin: 0.0, end: 1.5).animate(CurvedAnimation(
                      parent: _createAnimation(),
                      curve: Curves.elasticOut,
                    )),
                    child: Text('ゴ〜！', style: TextStyle(fontSize: 72, fontWeight: FontWeight.bold, color: Colors.red.shade600)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// ゲームプレイ画面（9個の桃を同時表示）— 元のAndroidアプリのMoleGameDrawerと同様
  Widget _buildPlayingScreen(BuildContext context, GameBloc bloc) {
    final cells = bloc.peachCells;
    if (cells.isEmpty) return const Center(child: CircularProgressIndicator());

    // レベル表示（ももたろ画像）
    return Scaffold(
      backgroundColor: Colors.orange.shade50,
      appBar: PreferredSize(preferredSize: const Size.fromHeight(kToolbarHeight), child: _buildGameAppBarWidget(bloc)),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // 縦幅（高さ）を基準にレイアウトする
          const timeBarHeight = 6.0;
          const levelDisplayHeight = 52.0;
          const paddingTotal = 16.0;
          final availableHeight = constraints.maxHeight - timeBarHeight - levelDisplayHeight - paddingTotal;

          // 3x3グリッド（3行）の高さを基準にセルサイズを計算
          final cellSideFromHeight = (availableHeight / 3).clamp(50.0, 180.0);

          return Column(
            children: [
              _buildTimeBar(bloc),
              _buildLevelDisplay(bloc),
              SizedBox(
                height: availableHeight.clamp(200.0, double.infinity),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: GridView.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 4,
                      mainAxisSpacing: 4,
                      childAspectRatio: cellSideFromHeight / cellSideFromHeight,
                    ),
                    itemCount: cells.length,
                    itemBuilder: (context, index) {
                      return _buildPeachCell(context, bloc, cells[index], index);
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGameAppBarWidget(GameBloc bloc) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.close, color: Colors.orange.shade700),
        onPressed: () => bloc.resetGame(),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: bloc.timeRemaining.inSeconds <= 5 ? Colors.red.withValues(alpha: 0.8) : Colors.orange.shade600,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.timer, size: 16, color: Colors.white),
                const SizedBox(width: 4),
                Text('${bloc.timeRemaining.inSeconds}', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.green.shade300),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, size: 16, color: Colors.green.shade700),
                const SizedBox(width: 4),
                Text('${bloc.correctCount}', style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 残り時間バー（画面下部）— 元のAndroidアプリのdrawTimer()と同様
  Widget _buildTimeBar(GameBloc bloc) {
    final remaining = bloc.timeRemaining.inSeconds;
    // Use the GameBloc's overall duration for proper percentage calculation
    final total = GameBloc.overallGameDurationSeconds;

    return Container(
      height: 6,
      color: Colors.orange.shade200.withValues(alpha: 0.5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth * (remaining / total);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOut,
            width: width.clamp(0.0, constraints.maxWidth),
            height: 6,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Colors.red.shade400,
                remaining > 10 ? Colors.orange.shade500 : Colors.red.shade600,
              ]),
            ),
          );
        },
      ),
    );
  }

  /// レベル表示（ももたろ画像）— 元のAndroidアプリのdrawLevelImage()と同様
  Widget _buildLevelDisplay(GameBloc bloc) {
    final level = bloc.currentLevel;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('レベル', style: TextStyle(color: Colors.orange.shade700, fontSize: 14)),
          const SizedBox(width: 8),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [Colors.orange.shade200, Colors.red.shade200]),
            ),
            child: Center(
              child: Text('$level', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  /// 桃のセル表示（回答済み or 未回答）— 元のAndroidアプリのMoleGameDrawer.drawPeach()と同様
  Widget _buildPeachCell(BuildContext context, GameBloc bloc, PeachCellState cell, int index) {
    // 既に回答済みの桃（○×表示）— drawGameAnswer()と同様
    if (cell.isAnswered != null) {
      return _buildAnswerResultOverlay(bloc, cell, index);
    }

    // 未回答の桃 — 選択肢テキストを表示
    return GestureDetector(
      onTap: () => bloc.tapPeach(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [Colors.orange.shade300, Colors.orange.shade500],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Center(
          child: LayoutBuilder(
            builder: (context, boxConstraints) {
              final cellSize = boxConstraints.maxHeight.clamp(boxConstraints.minWidth, boxConstraints.maxWidth).toDouble();
              if (cellSize < 60) {
                return Text(cell.answerText.isNotEmpty ? cell.answerText : '?',
                    style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold));
              }
              final optionFontSize = (cellSize * 0.13).clamp(11.0, 20.0);
              final maxChars = ((cellSize * 0.7) / (optionFontSize * 0.6)).round().clamp(2, 40);

              return Text(
                cell.answerText.isNotEmpty ? _truncateText(cell.answerText, maxChars.toDouble(), context) : '?',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.95), fontSize: optionFontSize, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              );
            },
          ),
        ),
      ),
    );
  }

  /// 回答結果オーバーレイ（○×表示）— 元のAndroidアプリのMoleGameDrawer.drawGameAnswer()と同様
  Widget _buildAnswerResultOverlay(GameBloc bloc, PeachCellState cell, int index) {
    final isCorrect = cell.isCorrect;

    return GestureDetector(
      onTap: () => bloc.tapPeach(index), // タップ無視（再生成前）
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [Colors.orange.shade300, Colors.orange.shade500]),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Stack(children: [
          // 桃の背景（少し透過）
          Center(
            child: Text(cell.answerText.isNotEmpty ? _truncateText(cell.answerText, 10.0, context) : '?',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14, fontWeight: FontWeight.bold)),
          ),
          // ○ または × マーク（元のAndroidアプリと同様に大きく表示）
          Center(
            child: Icon(isCorrect ? Icons.check_circle : Icons.cancel,
                color: isCorrect ? Colors.green.shade300 : Colors.red.shade400, size: 60, weight: 800),
          ),
        ]),
      ),
    );
  }

  /// ゲーム終了画面（元のAndroidアプリのdrawGameOverMessage()と同様）
  Widget _buildFinishedScreen(GameBloc bloc) {
    final result = bloc.result;

    return Scaffold(
      appBar: AppBar(title: const Text('ゲーム結果'), backgroundColor: Colors.orange.shade600),
      body: Center(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.pets, size: 100, color: Colors.orange.shade600),
                const SizedBox(height: 16),

                Text('ゲーム終了！', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('${bloc.correctCount} / ${bloc.answers.length} 正解', style: TextStyle(fontSize: 20)),
                const SizedBox(height: 4),

                if (result != null) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      '${(result.categoryScores.isNotEmpty ? result.categoryScores.values.reduce((a, b) => a + b) / result.categoryScores.length * 100 : 0).toStringAsFixed(0)}点',
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.orange.shade700)),
                  ),

                  ...result.categoryScores.entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(_categoryName(entry.key), style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(width: 8),
                        Container(width: 150, height: 8, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4)),
                          child: FractionallySizedBox(alignment: Alignment.centerLeft, widthFactor: entry.value.clamp(0.0, 1.0),
                            child: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.orange.shade400, Colors.red.shade300]), borderRadius: BorderRadius.circular(4)))),
                        ),
                        const SizedBox(width: 8),
                        Text('${(entry.value * 100).toStringAsFixed(0)}%', style: TextStyle(fontWeight: FontWeight.w600)),
                      ]),
                    );
                  }),

                  if (bloc.maxCorrectCombo > 0) ...[
                    const SizedBox(height: 16),
                    Text('最高連続正解: ${bloc.maxCorrectCombo}', style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold)),
                  ],
                  if (bloc.maxWrongCombo > 0) ...[
                    Text('最高連続ミス: ${bloc.maxWrongCombo}', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.bold)),
                  ],

                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () => bloc.startGame(),
                    icon: Icon(Icons.refresh, size: 24),
                    label: Text('もう一度'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade600, foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), textStyle: TextStyle(fontSize: 18)),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }

  /// カテゴリIDから日本語名を取得する
  String _categoryName(int id) {
    switch (id) {
      case 1: return '土地';
      case 2: return '人物';
      case 3: return '食べ物';
      case 4: return '銘品その他';
      default: return 'その他';
    }
  }

  String _truncateText(String text, double maxChars, BuildContext context) {
    int maxCharCount = (maxChars).round().clamp(1, 50);
    if (text.length <= maxCharCount) return text;
    return '${text.substring(0, maxCharCount)}...';
  }

  AnimationController? _animationController;

  Animation<double> _createAnimation() {
    if (_animationController == null) {
      _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    }
    return Tween(begin: 0.0, end: 1.0).animate(_animationController!);
  }
}
