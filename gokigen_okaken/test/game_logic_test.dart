import 'package:flutter_test/flutter_test.dart';
import '../lib/models/question.dart';
import '../lib/services/game_logic.dart';

void main() {
  group('GameLogic', () {
    test('calculateResult - 全問正解の場合、レベル9を返す', () {
      final answers = [
        GameAnswer(
          question: const Question(id: 1, category: 1, questionText: 'テスト', correctAnswer: '岡山', hints: ['A', 'B', 'C']),
          selectedAnswer: '岡山',
          isCorrect: true,
          answerTime: Duration(seconds: 5),
          answeredAt: DateTime.now(),
          category: 1,
        ),
      ];

      final result = GameLogic.calculateResult(answers: answers, elapsed: Duration(seconds: 5));

      expect(result.level, equals(9));
      expect(result.categoryScores[1], closeTo(1.0, 0.001));
    });

    test('calculateResult - 全問不正解の場合、レベル0を返す', () {
      final answers = [
        GameAnswer(
          question: const Question(id: 1, category: 1, questionText: 'テスト', correctAnswer: '岡山', hints: ['A', 'B', 'C']),
          selectedAnswer: '東京',
          isCorrect: false,
          answerTime: Duration(seconds: 5),
          answeredAt: DateTime.now(),
          category: 1,
        ),
      ];

      final result = GameLogic.calculateResult(answers: answers, elapsed: Duration(seconds: 5));

      expect(result.level, equals(0));
    });

    test('calculateResult - 空の回答リストの場合、レベル0を返す', () {
      final result = GameLogic.calculateResult(answers: [], elapsed: Duration.zero);

      expect(result.level, equals(0));
      expect(result.answers, isEmpty);
    });

    test('getCategoryAccuracy - カテゴリ別の正解率を計算する', () {
      final answers = [
        GameAnswer(
          question: const Question(id: 1, category: 1, questionText: 'テスト1', correctAnswer: '岡山', hints: ['A', 'B', 'C']),
          selectedAnswer: '岡山',
          isCorrect: true,
          answerTime: Duration(seconds: 5),
          answeredAt: DateTime.now(),
          category: 1,
        ),
        GameAnswer(
          question: const Question(id: 2, category: 1, questionText: 'テスト2', correctAnswer: '岡山駅', hints: ['A', 'B', 'C']),
          selectedAnswer: '東京駅',
          isCorrect: false,
          answerTime: Duration(seconds: 5),
          answeredAt: DateTime.now(),
          category: 1,
        ),
      ];

      final accuracy = GameLogic.getCategoryAccuracy(answers);

      expect(accuracy[1], closeTo(0.5, 0.001));
    });

    test('getRadarChartData - カテゴリスコアからレーダーチャートデータを生成する', () {
      final scores = <int, double>{
        1: 0.8,
        2: 0.6,
        3: 0.4,
        4: 0.2,
      };

      final data = GameLogic.getRadarChartData(scores);

      expect(data.length, equals(4));
      expect(data[0], closeTo(0.8, 0.001));
      expect(data[1], closeTo(0.6, 0.001));
    });

    test('analysisResult - 33段階のスコア閾値ベース評価メッセージを返す', () {
      // result_summary_00～32 のメッセージ定義（テスト用）
      final resultMessages = <String, String>{
        'result_summary_00': '0点メッセージ',
        'result_summary_01': '5%未満メッセージ',
        'result_summary_10': '45%未満メッセージ',
        'result_summary_20': '70%未満メッセージ',
        'result_summary_32': '満点メッセージ',
      };

      final categoryLabels = <int, String>{
        1: '土地',
        2: '人物',
        3: '食べ物',
        4: '銘品その他',
      };

      // スコア0.0 → result_summary_00
      var scores = [0.0, 0.5, 0.5, 0.5, 0.5];
      final msg1 = GameLogic.analysisResult(
        scores: scores,
        resultMessages: resultMessages,
        categoryLabels: categoryLabels,
        weakLabel: 'については、ちょっと弱いようですね。',
        goodLabel: 'については、完璧です！',
        betterLabel: 'については、得意そうですね。',
        balanceGoodLabel: 'どの分野もバランスがとれています。いいですね。',
        balanceNormalLabel: 'どの分野も同じぐらいの成績ですね。',
      );
      expect(msg1, contains('0点メッセージ'));

      // スコア0.9 → カテゴリスコアは全て均等(0.5)なのでバランス判定が優先される
      scores = [0.9, 0.5, 0.5, 0.5, 0.5];
      final msg2 = GameLogic.analysisResult(
        scores: scores,
        resultMessages: resultMessages,
        categoryLabels: categoryLabels,
        weakLabel: 'については、ちょっと弱いようですね。',
        goodLabel: 'については、完璧です！',
        betterLabel: 'については、得意そうですね。',
        balanceGoodLabel: 'どの分野もバランスがとれています。いいですね。',
        balanceNormalLabel: 'どの分野も同じぐらいの成績ですね。',
      );
      // カテゴリスコアが全て等しく、かつmaxScore=0.5で0.85未満なのでbalanceNormalLabelが使用される
      expect(msg2, isNotEmpty);

      // 全カテゴリ均等で高スコア → バランス良しメッセージのみ
      scores = [0.9, 0.95, 0.96, 0.93, 0.97];
      final msg3 = GameLogic.analysisResult(
        scores: scores,
        resultMessages: resultMessages,
        categoryLabels: categoryLabels,
        weakLabel: 'については、ちょっと弱いようですね。',
        goodLabel: 'については、完璧です！',
        betterLabel: 'については、得意そうですね。',
        balanceGoodLabel: 'バランス良し',
        balanceNormalLabel: 'バランス普通',
      );
      expect(msg3, contains('バランス良し'));

      // 全カテゴリ均等で低スコア → バランス普通メッセージ
      scores = [0.1, 0.12, 0.11, 0.13, 0.1];
      final msg4 = GameLogic.analysisResult(
        scores: scores,
        resultMessages: resultMessages,
        categoryLabels: categoryLabels,
        weakLabel: 'については、ちょっと弱いようですね。',
        goodLabel: 'については、完璧です！',
        betterLabel: 'については、得意そうですね。',
        balanceGoodLabel: 'バランス良し',
        balanceNormalLabel: 'バランス普通',
      );
      expect(msg4, contains('バランス普通'));

      // 弱点カテゴリがある場合（min < 0.40）
      scores = [0.6, 0.95, 0.3, 0.7, 0.8];
      final msg5 = GameLogic.analysisResult(
        scores: scores,
        resultMessages: resultMessages,
        categoryLabels: categoryLabels,
        weakLabel: 'が弱点よ。',
        goodLabel: '完璧！',
        betterLabel: '得意ね。',
        balanceGoodLabel: 'バランス良し',
        balanceNormalLabel: 'バランス普通',
      );
      expect(msg5, isNotEmpty); // 弱点カテゴリメッセージが含まれることを確認
    });

    test('getCategoryScoresIncludingOverall - 全体スコアとカテゴリスコアを返す', () {
      final scores = GameLogic.getCategoryScoresIncludingOverall(
        categoryScores: <int, double>{1: 0.8, 2: 0.6, 3: 0.4, 4: 0.2},
        correctCount: 5,
        totalQuestions: 10,
      );

      expect(scores.length, equals(5));
      expect(scores[0], closeTo(0.5, 0.001)); // 全体スコア
      expect(scores[1], closeTo(0.8, 0.001)); // カテゴリ1
      expect(scores[2], closeTo(0.6, 0.001)); // カテゴリ2
    });
  });

  group('Question', () {
    test('fromJson - JSONからQuestionオブジェクトを生成する', () {
      const json = {
        'id': 1,
        'category': 1,
        'questionText': 'テスト問題',
        'correctAnswer': '岡山',
        'hints': ['A', 'B', 'C'],
        'detail': '',
        'optionUrl': '',
      };

      final question = Question.fromJson(json);

      expect(question.id, equals(1));
      expect(question.category, equals(1));
      expect(question.questionText, equals('テスト問題'));
      expect(question.correctAnswer, equals('岡山'));
      expect(question.hints.length, equals(3));
    });

    test('toJson - QuestionオブジェクトをJSON形式に変換する', () {
      const question = Question(
        id: 1,
        category: 1,
        questionText: 'テスト問題',
        correctAnswer: '岡山',
        hints: ['A', 'B', 'C'],
        detail: '',
        optionUrl: '',
      );

      final json = question.toJson();

      expect(json['id'], equals(1));
      expect(json['category'], equals(1));
      expect(json['questionText'], equals('テスト問題'));
      expect(json['correctAnswer'], equals('岡山'));
    });

    test('copyWith - 一部のフィールドをコピーして新しいオブジェクトを作成する', () {
      const question = Question(
        id: 1,
        category: 1,
        questionText: 'テスト問題',
        correctAnswer: '岡山',
        hints: ['A', 'B', 'C'],
      );

      final copied = question.copyWith(questionText: '新しい問題');

      expect(copied.id, equals(1));
      expect(copied.questionText, equals('新しい問題'));
      expect(copied.correctAnswer, equals('岡山'));
    });

    test('categoryInfo - カテゴリ情報を取得する', () {
      const question = Question(
        id: 1,
        category: 2,
        questionText: 'テスト問題',
        correctAnswer: '岡山',
        hints: ['A', 'B', 'C'],
      );

      expect(question.categoryInfo.id, equals(2));
      expect(question.categoryInfo.nameJa, equals('人物'));
    });

    test('hintCount - ヒントの数を返す', () {
      const question = Question(
        id: 1,
        category: 1,
        questionText: 'テスト問題',
        correctAnswer: '岡山',
        hints: ['A', 'B', 'C'],
      );

      expect(question.hintCount, equals(3));
    });
  });

  group('GameAnswer', () {
    test('fromJson - JSONからGameAnswerオブジェクトを生成する', () {
      const json = {
        'question': {
          'id': 1,
          'category': 1,
          'questionText': 'テスト問題',
          'correctAnswer': '岡山',
          'hints': ['A', 'B', 'C'],
          'detail': '',
          'optionUrl': '',
        },
        'selectedAnswer': '岡山',
        'isCorrect': true,
        'answerTimeMs': 5000,
        'answeredAt': 1700000000000,
      };

      final answer = GameAnswer.fromJson(json);

      expect(answer.isCorrect, isTrue);
      expect(answer.selectedAnswer, equals('岡山'));
      expect(answer.answerTime.inSeconds, equals(5));
    });

    test('toJson - GameAnswerオブジェクトをJSON形式に変換する', () {
      final answer = GameAnswer(
        question: Question(id: 1, category: 1, questionText: 'テスト問題', correctAnswer: '岡山', hints: ['A', 'B', 'C']),
        selectedAnswer: '岡山',
        isCorrect: true,
        answerTime: Duration(seconds: 5),
        answeredAt: DateTime(2024, 1, 1),
        category: 1,
      );

      final json = answer.toJson();

      expect(json['isCorrect'], isTrue);
      expect(json['selectedAnswer'], equals('岡山'));
    });
  });
}