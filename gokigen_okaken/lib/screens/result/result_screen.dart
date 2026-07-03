import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../blocs/game_bloc.dart';
import '../../models/question.dart';
import '../../services/game_logic.dart';
import '../../widgets/detail_dialog.dart';

/// 結果画面（レーダーチャート + 詳細回答一覧）
class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<GameBloc>(
        builder: (context, bloc, child) {
          final result = bloc.result;
          if (result == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text('結果データがありません', style: TextStyle(fontSize: 18, color: Colors.grey)),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                    child: const Text('タイトルに戻る'),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              _buildTopBar(context, bloc),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildRadarChart(result.categoryScores),
                      const SizedBox(height: 16),
                      _buildScoreSummary(bloc, result),
                      const SizedBox(height: 16),
                      _buildCategoryDetails(result.categoryScores),
                      const SizedBox(height: 16),
                      _buildAnswerList(context, bloc.answers),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, GameBloc bloc) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.orange.shade700),
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
          ),
          const Spacer(),
          TextButton.icon(
            icon: Icon(Icons.share_outlined, size: 18),
            label: const Text('共有'),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildRadarChart(Map<int, double> categoryScores) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('カテゴリ別スコア', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: CustomPaint(painter: RadarChartPainter(categoryScores: categoryScores)),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreSummary(GameBloc bloc, GameResult result) {
    final correctCount = bloc.correctCount;
    final totalQuestions = bloc.answers.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Colors.orange.shade50, Colors.amber.shade50]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.pets, size: 32, color: Colors.orange.shade600),
            const SizedBox(width: 12),
            Text('レベル ${result.level}', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.orange.shade700)),
          ]),
          const SizedBox(height: 12),
          Text('$correctCount / $totalQuestions 正解', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          if (totalQuestions > 0) ...[
            const SizedBox(height: 4),
            Text('(${(correctCount / totalQuestions * 100).toStringAsFixed(0)}%)', style: TextStyle(fontSize: 16, color: Colors.grey.shade600)),
          ],
          const SizedBox(height: 8),
          // スコア閾値ベースの33段階評価メッセージ（オリジナルAndroidアプリ準拠）
          Text(_getAnalysisResultMessage(bloc, result),
              textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: Colors.grey.shade700)),
        ],
      ),
    );
  }

  /// オリジナルAndroidアプリのResultDrawer.analysisResultに準拠した評価メッセージを生成する
  String _getAnalysisResultMessage(GameBloc bloc, GameResult result) {
    if (bloc.answers.isEmpty) return '問題なし';

    final correctCount = bloc.correctCount;
    final totalQuestions = bloc.answers.length;

    // カテゴリ別のスコア（全体スコア含む）を取得
    final scores = GameLogic.getCategoryScoresIncludingOverall(
      categoryScores: result.categoryScores,
      correctCount: correctCount,
      totalQuestions: totalQuestions,
    );

    // result_summary_00～32 のメッセージ定義（オリジナルAndroidアプリのstrings.xmlに完全準拠）
    final resultMessages = <String, String>{
      'result_summary_00': 'え～～、マジメにやってたの？ちょっとー、岡山のこと知らなすぎだよー。',
      'result_summary_01': 'うーん、岡山のこと、ぼくがちゃんとおしえないとダメなのかなぁ？？',
      'result_summary_02': 'うーん、うーん、こまったな、問題が良くなかった？',
      'result_summary_03': 'うーん、問題が良くなかった？',
      'result_summary_04': 'あれ、、、ぼくの問題の出し方が良くなかったのかな。。',
      'result_summary_05': 'あれ、むずかしかった？',
      'result_summary_06': 'いやー、もうちょっと岡山のこと知っていて欲しかったなぁ。ざんねん。',
      'result_summary_07': 'うーん、もうちょっと岡山のこと知っていて欲しかったなぁ。ざんねん。',
      'result_summary_08': 'うーん、もうちょっと、岡山のこと知っておいて欲しかったなあ。',
      'result_summary_09': '岡山のこと、もう少し知っておくといいと思います。',
      'result_summary_10': 'もうちょっと岡山のこと、知っておいた方が良いとおもいます。',
      'result_summary_11': 'これからいろいろ岡山のこと、知っていきましょう。',
      'result_summary_12': 'うーん、岡山のこと、知っておいた方がよいかもしれないですよ。',
      'result_summary_13': 'うーん、岡山のこと、もう少し知っていても良いかもしれませんね。',
      'result_summary_14': 'うーん、岡山のこと、知らないこともいろいろあるようですね。',
      'result_summary_15': 'うーん、これぐらい岡山のことしっているのであれば、いいんじゃあないですか。',
      'result_summary_16': 'まあ、これくらい岡山のこと知っていればいいんじゃあないですか。',
      'result_summary_17': '岡山のこと、まあまあの知っていますね。',
      'result_summary_18': '岡山のこと、知っていますね。',
      'result_summary_19': '岡山のこと、ちゃぁんと知っていますね。',
      'result_summary_20': '岡山のこと、これだけ知っていれば十分ですね。',
      'result_summary_21': '岡山について、これだけ知っていれば十分ですね。',
      'result_summary_22': '岡山のこと、ちゃんと知っていますね。',
      'result_summary_23': 'おお、岡山のこと、ちゃんと知っていますね。  うれしいです！',
      'result_summary_24': 'やりますね。岡山のこと、ちゃんとわかっていますね。',
      'result_summary_25': '岡山のこと、くわしいですね。',
      'result_summary_26': 'おお、岡山のこと、すっごく、くわしいですねー。',
      'result_summary_27': 'さすがです、すっごく岡山のこと、くわしいですね！',
      'result_summary_28': 'おぉ～～、ほとんど正解ですねー。さすがです！',
      'result_summary_29': 'おぉぉ～～、ほとんど正解ですねー。さすがです！',
      'result_summary_30': 'すごーい！ ほとんど満点ですね～。',
      'result_summary_31': 'すごーい！ 何も言うことありません。だつぼうです！',
      'result_summary_32': 'すごーい！ もう何も言うことありません。だつぼうです！',
    };

    // カテゴリラベル（オリジナルAndroidアプリのstrings.xmlに完全準拠）
    final categoryLabels = <int, String>{
      1: Category.values.firstWhere((c) => c.id == 1).displayName,
      2: Category.values.firstWhere((c) => c.id == 2).displayName,
      3: Category.values.firstWhere((c) => c.id == 3).displayName,
      4: Category.values.firstWhere((c) => c.id == 4).displayName,
    };

    return GameLogic.analysisResult(
      scores: scores,
      resultMessages: resultMessages,
      categoryLabels: categoryLabels,
      weakLabel: 'については、ちょっと弱いようですね。',
      goodLabel: 'については、完璧です！',
      betterLabel: 'については、得意そうですね。',
      balanceGoodLabel: 'どの分野もバランスがとれています。いいですね。',
      balanceNormalLabel: 'どの分野も同じぐらいの成績ですね。',
    );
  }

  Widget _buildCategoryDetails(Map<int, double> categoryScores) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('カテゴリ別詳細', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        ...Category.values.map((cat) {
          final score = categoryScores[cat.id] ?? 0.0;
          return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(
            children: [
              SizedBox(width: 80, child: Text(cat.displayName, style: TextStyle(fontSize: 14))),
              Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: score, minHeight: 8, backgroundColor: Colors.grey.shade200, valueColor: AlwaysStoppedAnimation<Color>(_getCategoryColor(cat.id))))),
              const SizedBox(width: 12),
              SizedBox(width: 48, child: Text('${(score * 100).toStringAsFixed(0)}%', textAlign: TextAlign.right, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
            ],
          ));
        }),
      ]),
    );
  }

  Widget _buildAnswerList(BuildContext context, List<GameAnswer> answers) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('回答一覧', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        ...answers.asMap().entries.map((entry) => _buildAnswerItem(context, entry.value, entry.key)),
      ]),
    );
  }

  Widget _buildAnswerItem(BuildContext context, GameAnswer answer, int index) {
    return GestureDetector(
      onTap: () => showDialog<void>(
        context: context,
        builder: (dialogContext) => DetailDialog(answer: answer),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: answer.isCorrect ? Colors.green.shade50 : Colors.red.shade50,
          borderRadius: BorderRadius.circular(8), border: Border.all(color: answer.isCorrect ? Colors.green.shade200 : Colors.red.shade200),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(answer.isCorrect ? Icons.check_circle : Icons.cancel, size: 18, color: answer.isCorrect ? Colors.green : Colors.red),
            const SizedBox(width: 8), Text('第${index + 1}問', style: TextStyle(fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 4),
          Text(answer.question.questionText, style: TextStyle(fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Row(children: [
            Icon(Icons.pets, size: 14, color: Colors.grey.shade600), const SizedBox(width: 4),
            Text('正解: ${answer.question.correctAnswer}', style: TextStyle(fontSize: 12, color: Colors.green.shade700)),
          ]),
          if (!answer.isCorrect) ...[
            const SizedBox(height: 2), Row(children: [
              Icon(Icons.close, size: 14, color: Colors.grey.shade600), const SizedBox(width: 4),
              Text('あなたの回答: ${answer.selectedAnswer}', style: TextStyle(fontSize: 12, color: Colors.red.shade700)),
            ]),
          ],
        ]),
      ),
    );
  }

  Color _getCategoryColor(int categoryId) {
    switch (categoryId) {
      case 1: return Colors.blue; case 2: return Colors.green;
      case 3: return Colors.orange; case 4: return Colors.purple; default: return Colors.grey;
    }
  }
}

class RadarChartPainter extends CustomPainter {
  final Map<int, double> categoryScores;
  RadarChartPainter({required this.categoryScores});

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final radius = math.min(centerX, centerY) * 0.8;
    const numAxes = 4;
    final angleStep = (2 * math.pi) / numAxes;
    final startAngle = -math.pi / 2;

    for (var level = 1; level <= 5; level++) {
      final r = radius * level / 5;
      final points = <Offset>[];
      for (var i = 0; i < numAxes; i++) {
        final angle = startAngle + i * angleStep;
        points.add(Offset(centerX + r * math.cos(angle), centerY + r * math.sin(angle)));
      }
      canvas.drawPath(Path()..addPolygon(points, true), Paint()..color = Colors.grey.withOpacity(0.15)..style = PaintingStyle.fill);
      canvas.drawPath(Path()..addPolygon(points, true), Paint()..color = Colors.grey.withOpacity(0.3)..style = PaintingStyle.stroke..strokeWidth = 1);
    }

    final dataPoints = <Offset>[];
    for (var i = 0; i < numAxes; i++) {
      final catId = Category.categoryIds[i];
      final score = categoryScores[catId] ?? 0.0;
      final angle = startAngle + i * angleStep;
      dataPoints.add(Offset(centerX + radius * score * math.cos(angle), centerY + radius * score * math.sin(angle)));
    }

    canvas.drawPath(Path()..addPolygon(dataPoints, true), Paint()..color = Colors.orange.withOpacity(0.3)..style = PaintingStyle.fill);
    canvas.drawPath(Path()..addPolygon(dataPoints, true), Paint()..color = Colors.orange.shade700..style = PaintingStyle.stroke..strokeWidth = 2);

    for (var i = 0; i < dataPoints.length; i++) {
      final colors = [Colors.blue, Colors.green, Colors.orange, Colors.purple];
      canvas.drawCircle(dataPoints[i], 5, Paint()..color = Colors.white..style = PaintingStyle.fill);
      canvas.drawCircle(dataPoints[i], 4, Paint()..color = colors[i]..style = PaintingStyle.fill);
    }

    for (var i = 0; i < numAxes; i++) {
      final catId = Category.categoryIds[i];
      final angle = startAngle + i * angleStep;
      final labelRadius = radius + 24;
      final labelText = Category.values.firstWhere((c) => c.id == catId).displayName;
      final textPainter = TextPainter(textDirection: TextDirection.ltr);
      textPainter.text = TextSpan(text: labelText, style: TextStyle(fontSize: 12, color: Colors.grey.shade700));
      textPainter.layout();
      final x = centerX + labelRadius * math.cos(angle) - textPainter.width / 2;
      final y = centerY + labelRadius * math.sin(angle) - textPainter.height / 2;
      textPainter.paint(canvas, Offset(x, y));
    }
  }

  @override
  bool shouldRepaint(covariant RadarChartPainter oldDelegate) => categoryScores != oldDelegate.categoryScores;
}