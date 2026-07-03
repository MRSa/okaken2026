import '../models/question.dart';

/// ゲームロジック（スコア計算・レベル判定）
class GameLogic {
  static const int gameDurationSeconds = 25;
  static const int levelCount = 10; // レベル 0〜9

  /// ゲーム終了時の結果を計算する
  static GameResult calculateResult({
    required List<GameAnswer> answers,
    required Duration elapsed,
  }) {
    final totalQuestions = answers.length;
    if (totalQuestions == 0) {
      return const GameResult(
        level: 0,
        categoryScores: {},
        answers: [],
      );
    }

    // カテゴリ別の正解率を計算
    final Map<int, int> categoryCorrect = {};
    final Map<int, int> categoryTotal = {};

    for (final answer in answers) {
      final catId = answer.question.category;
      categoryTotal[catId] = (categoryTotal[catId] ?? 0) + 1;
      if (answer.isCorrect) {
        categoryCorrect[catId] = (categoryCorrect[catId] ?? 0) + 1;
      }
    }

    final Map<int, double> categoryScores = {};
    for (final catId in Category.categoryIds) {
      final total = categoryTotal[catId] ?? 0;
      if (total > 0) {
        final correct = categoryCorrect[catId] ?? 0;
        categoryScores[catId] = correct / total; // 正解率 (0.0〜1.0)
      } else {
        categoryScores[catId] = 0.0;
      }
    }

    // レベルを計算（0〜9）
    final level = _calculateLevel(answers: answers, totalQuestions: totalQuestions);

    return GameResult(
      level: level,
      categoryScores: categoryScores,
      answers: answers,
    );
  }

  /// レベルを計算する（既存Androidアプリのロジックに従う）
  static int _calculateLevel({
    required List<GameAnswer> answers,
    required int totalQuestions,
  }) {
    if (totalQuestions == 0) return 0;

    final correctCount = answers.where((a) => a.isCorrect).length;
    final rate = correctCount / totalQuestions;

    // 正解率に応じてレベルを決定（既存アプリのロジックに準拠）
    if (rate >= 1.0) return 9;
    if (rate >= 0.85) return 8;
    if (rate >= 0.75) return 7;
    if (rate >= 0.65) return 6;
    if (rate >= 0.55) return 5;
    if (rate >= 0.45) return 4;
    if (rate >= 0.35) return 3;
    if (rate >= 0.25) return 2;
    if (rate >= 0.15) return 1;
    return 0;
  }

  /// カテゴリ別の正解数を取得
  static Map<int, int> getCategoryCorrectCount(List<GameAnswer> answers) {
    final result = <int, int>{};
    for (final catId in Category.categoryIds) {
      result[catId] = 0;
    }
    for (final answer in answers) {
      if (answer.isCorrect) {
        result[answer.question.category] = (result[answer.question.category] ?? 0) + 1;
      }
    }
    return result;
  }

  /// カテゴリ別の回答数を取得
  static Map<int, int> getCategoryTotalCount(List<GameAnswer> answers) {
    final result = <int, int>{};
    for (final catId in Category.categoryIds) {
      result[catId] = 0;
    }
    for (final answer in answers) {
      result[answer.question.category] = (result[answer.question.category] ?? 0) + 1;
    }
    return result;
  }

  /// カテゴリ別の正解率を計算
  static Map<int, double> getCategoryAccuracy(List<GameAnswer> answers) {
    final correct = getCategoryCorrectCount(answers);
    final total = getCategoryTotalCount(answers);
    final result = <int, double>{};
    for (final catId in Category.categoryIds) {
      if (total[catId] != null && total[catId]! > 0) {
        result[catId] = correct[catId]! / total[catId]!;
      } else {
        result[catId] = 0.0;
      }
    }
    return result;
  }

  /// レーダーチャート用のデータを生成（カテゴリスコアに基づく）
  static List<double> getRadarChartData(Map<int, double> categoryScores) {
    final data = <double>[];
    for (final catId in Category.categoryIds) {
      data.add(categoryScores[catId] ?? 0.0);
    }
    return data;
  }

  /// カテゴリ別のスコア（全体スコア含む）を取得する
  static List<double> getCategoryScoresIncludingOverall({
    required Map<int, double> categoryScores,
    required int correctCount,
    required int totalQuestions,
  }) {
    final overallScore = totalQuestions > 0 ? correctCount / totalQuestions : 0.0;
    return [
      overallScore, // [0]: 全体スコア
      categoryScores[1] ?? 0.0, // [1]: カテゴリ1（場所）
      categoryScores[2] ?? 0.0, // [2]: カテゴリ2（人物）
      categoryScores[3] ?? 0.0, // [3]: カテゴリ3（食べ物）
      categoryScores[4] ?? 0.0, // [4]: カテゴリ4（有名なもの）
    ];
  }

  /// ゲーム結果を解析して回答評価メッセージを生成する（オリジナルAndroidアプリのResultDrawer.analysisResultに準拠）
  /// resultMessages: result_summary_00～32 の文字列リスト
  static String analysisResult({
    required List<double> scores, // [0]=全体, [1..4]=カテゴリ別スコア
    required Map<String, String> resultMessages, // result_summary_XX → メッセージ
    required Map<int, String> categoryLabels, // カテゴリID → ラベル名
    required String? weakLabel, // "については、ちょっと弱いようですね。" 的なラベル
    required String? goodLabel, // "については、完璧です！" 的なラベル
    required String? betterLabel, // "については、得意そうですね。" 的なラベル
    required String? balanceGoodLabel, // "どの分野もバランスがとれています。いいですね。" 的なラベル
    required String? balanceNormalLabel, // "どの分野も同じぐらいの成績ですね。" 的なラベル
    String appCredit = '', // クレジット情報（共有時のみ使用）
  }) {
    final score = scores[0];
    final score1 = scores[1];
    final score2 = scores[2];
    final score3 = scores[3];
    final score4 = scores[4];

    // スコア閾値に基づいて result_summary のリソースキーを決定（オリジナルのロジックに完全準拠）
    String resKey;
    if (score <= 0.00) {
      resKey = 'result_summary_00';
    } else if (score < 0.05) {
      resKey = 'result_summary_01';
    } else if (score < 0.10) {
      resKey = 'result_summary_02';
    } else if (score < 0.15) {
      resKey = 'result_summary_03';
    } else if (score < 0.20) {
      resKey = 'result_summary_04';
    } else if (score < 0.25) {
      resKey = 'result_summary_05';
    } else if (score < 0.30) {
      resKey = 'result_summary_06';
    } else if (score < 0.35) {
      resKey = 'result_summary_07';
    } else if (score < 0.40) {
      resKey = 'result_summary_08';
    } else if (score < 0.425) {
      resKey = 'result_summary_09';
    } else if (score < 0.450) {
      resKey = 'result_summary_10';
    } else if (score < 0.475) {
      resKey = 'result_summary_11';
    } else if (score < 0.500) {
      resKey = 'result_summary_12';
    } else if (score < 0.525) {
      resKey = 'result_summary_13';
    } else if (score < 0.550) {
      resKey = 'result_summary_14';
    } else if (score < 0.575) {
      resKey = 'result_summary_15';
    } else if (score < 0.600) {
      resKey = 'result_summary_16';
    } else if (score < 0.625) {
      resKey = 'result_summary_17';
    } else if (score < 0.650) {
      resKey = 'result_summary_18';
    } else if (score < 0.675) {
      resKey = 'result_summary_19';
    } else if (score < 0.700) {
      resKey = 'result_summary_20';
    } else if (score < 0.725) {
      resKey = 'result_summary_21';
    } else if (score < 0.750) {
      resKey = 'result_summary_22';
    } else if (score < 0.800) {
      resKey = 'result_summary_23';
    } else if (score < 0.825) {
      resKey = 'result_summary_24';
    } else if (score < 0.850) {
      resKey = 'result_summary_25';
    } else if (score < 0.875) {
      resKey = 'result_summary_26';
    } else if (score < 0.900) {
      resKey = 'result_summary_27';
    } else if (score < 0.925) {
      resKey = 'result_summary_28';
    } else if (score < 0.950) {
      resKey = 'result_summary_29';
    } else if (score < 0.975) {
      resKey = 'result_summary_30';
    } else if (score < 0.995) {
      resKey = 'result_summary_31';
    } else {
      // score >= 0.995 (満点)
      resKey = 'result_summary_32';
    }

    final baseMessage = resultMessages[resKey] ?? '';

    // 最大・最小カテゴリスコアを取得
    final categoryScoresList = [score1, score2, score3, score4];
    final maxScore = categoryScoresList.reduce((a, b) => a > b ? a : b);
    final minScore = categoryScoresList.reduce((a, b) => a < b ? a : b);

    // 最大・最小のカテゴリIDを特定
    int? maxCatId;
    int? minCatId;
    for (var i = 0; i < categoryScoresList.length; i++) {
      final catId = (i + 1); // カテゴリID: 1〜4
      if (categoryScoresList[i] == maxScore) {
        maxCatId = catId;
      }
      if (categoryScoresList[i] == minScore) {
        minCatId = catId;
      }
    }

    String messageToShow = '';

    // 最大と最小の差が0.1以下の場合、バランス判定（追加メッセージとして連結）
    if ((maxScore - minScore) < 0.10) {
      if (maxScore > 0.85) {
        // 良い方向でバランスが取れている
        messageToShow = messageToShow + (balanceGoodLabel ?? '');
      } else {
        messageToShow = messageToShow + (balanceNormalLabel ?? '');
      }
    }

    // ある分野が弱い場合（min < 0.40）
    if (minScore < 0.40) {
      final weakCatLabel = minCatId != null ? categoryLabels[minCatId] ?? '' : '';
      messageToShow = messageToShow + '$weakCatLabel${weakLabel ?? ''}';
    }

    // ある分野が完璧な場合（max > 0.99）
    if (maxScore > 0.99) {
      final strongCatLabel = maxCatId != null ? categoryLabels[maxCatId] ?? '' : '';
      messageToShow = messageToShow + '$strongCatLabel${goodLabel ?? ''}';
    } else if (maxScore > 0.85) {
      // ある分野の成績が良い場合
      final strongCatLabel = maxCatId != null ? categoryLabels[maxCatId] ?? '' : '';
      messageToShow = messageToShow + '$strongCatLabel${betterLabel ?? ''}';
    }

    // baseMessage（result_summary_XX）を常に追加して完成
    if (messageToShow.isNotEmpty) {
      messageToShow = messageToShow + '　' + baseMessage;
    } else {
      messageToShow = baseMessage;
    }

    return messageToShow;
  }
}
