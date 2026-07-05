import 'dart:math';
import 'package:flutter/material.dart';
import '../models/question.dart';
import '../services/game_logic.dart';
import '../repositories/question_repository.dart';

/// ゲーム画面の状態
enum GameScreenStatus { idle, ready, go, playing, finished }

/// 各桃セルの回答結果（null=未回答, true=正解, false=不正解）
class PeachCellState {
  final bool? isAnswered; // null = 未回答
  final String answerText; // 表示された回答テキスト
  final bool isCorrect;    // これが正解かどうか

  const PeachCellState({this.isAnswered, required this.answerText, required this.isCorrect});

  static const PeachCellState empty = PeachCellState(isAnswered: null, answerText: '', isCorrect: false);
}

/// ゲームBLoC（状態管理）— もぐらたたきゲーム仕様
class GameBloc with ChangeNotifier {
  final QuestionRepository _repository = QuestionRepository();

  // ゲーム状態
  GameScreenStatus _status = GameScreenStatus.idle;

  /// 全問題リスト（データベースから取得）
  List<Question> _questions = [];

  /// 現在出題中の1つのQuestion
  Question? _currentQuestion;

  /// 9個の桃の状態（3x3グリッド、各セルに回答テキストと正解フラグ）
  List<PeachCellState> _peachCells = List.filled(9, PeachCellState.empty);

  /// 全体タイマー定数（オリジナルAndroidアプリ準拠: 25秒）
  static const int overallGameDurationSeconds = 25; // 全体タイマー（25秒）
  static const int perQuestionDurationSeconds = 30;  // 1問あたりの制限時間

  Duration _timeRemaining = const Duration(seconds: overallGameDurationSeconds);
  List<GameAnswer> _answers = [];
  GameResult? _result;

  // コマシステム関連（元のAndroidアプリと同様）
  int _comboCount = 0;
  bool _previousAnswerIsCorrect = false;
  int _maxWrongCombo = 0;
  int _maxCorrectCombo = 0;

  // レベル（ももたろ画像、元のAndroidアプリと同様のレベルシステム）
  int _currentLevel = 3;

  /// 実際に出題した質問数（タイムアウト時の未回答追加範囲を制御する）
  int _shownQuestionCount = 0;

  /// 回答済みかどうかのセット（どの桃が既にタップされたか）
  Set<int> _answeredPositions = {};


  // READY/GO ステップのタイミング
  Duration _readyTimer = Duration.zero;
  static const Duration showTitleMs = Duration(milliseconds: 1500);
  static const Duration showReadyMs = Duration(milliseconds: 750);

  // アクセサー
  GameScreenStatus get status => _status;
  List<Question> get questions => _questions;
  Question? get currentQuestion => _currentQuestion;
  List<PeachCellState> get peachCells => _peachCells;
  Duration get timeRemaining => _timeRemaining;
  List<GameAnswer> get answers => _answers;
  GameResult? get result => _result;

  // コマシステム関連アクセサー
  int get comboCount => _comboCount;
  bool get previousAnswerIsCorrect => _previousAnswerIsCorrect;
  int get maxWrongCombo => _maxWrongCombo;
  int get maxCorrectCombo => _maxCorrectCombo;
  int get currentLevel => _currentLevel;

  /// 正解数を取得する
  int get correctCount {
    return _answers.where((a) => a.isCorrect).length;
  }

  /// 残り時間の割合（0.0〜1.0）— 問題管理サービス用
  double get remainPercent {
    final time = const Duration(seconds: overallGameDurationSeconds).inMilliseconds - _timeRemaining.inMilliseconds;
    if (time < 0) return 0.0;
    return time / const Duration(seconds: overallGameDurationSeconds).inMilliseconds;
  }

  /// ゲームを開始する（初期化 → ready ステータスに遷移）
  Future<void> startGame() async {
    _questions = await _repository.loadQuestions();
    if (_questions.isEmpty) return;

    // カテゴリ別に問題を分類
    final Map<int, List<Question>> questionsByCategory = <int, List<Question>>{};
    for (final catId in Category.categoryIds) {
      questionsByCategory[catId] = [];
    }
    for (final q in _questions) {
      questionsByCategory[q.category]?.add(q);
    }

    // カテゴリごとにシャッフル（元のAndroidアプリと同様に250回）
    final shuffleCount = 250;
    for (final catId in Category.categoryIds) {
      final list = questionsByCategory[catId]!;
      if (list.length > 1) {
        for (int i = 0; i < shuffleCount; i++) {
          final idx1 = _rng.nextInt(list.length);
          final idx2 = _rng.nextInt(list.length);
          final temp = list[idx1];
          list[idx1] = list[idx2];
          list[idx2] = temp;
        }
      }
    }

    // カテゴリごとにシャッフルしたリストから、ラウンドロビンで交互に出題（最大9問）
    final orderedQuestions = <Question>[];

    // 各カテゴリのインデックスとサイズを管理する配列
    final catIndices = <int>[0, 0, 0, 0];
    final catSizes = Category.categoryIds.map((catId) => questionsByCategory[catId]?.length ?? 0).toList();

    // ラウンドロビンで最大9問出題（重複なし）
    while (orderedQuestions.length < 9) {
      bool allExhausted = true;
      for (int i = 0; i < 4 && orderedQuestions.length < 9; i++) {
        if (catIndices[i] < catSizes[i]) {
          allExhausted = false;
          final catId = Category.categoryIds[i];
          orderedQuestions.add(questionsByCategory[catId]![catIndices[i]++]);
        }
      }
      if (allExhausted) break; // 全カテゴリの質問を使い切った
    }

    // 9問に満たない場合、各カテゴリから残りの未使用質問を収集して追加
    if (orderedQuestions.length < 9) {
      final remaining = <Question>[];
      for (int i = 0; i < 4; i++) {
        final catId = Category.categoryIds[i];
        while (catIndices[i] < catSizes[i]) {
          remaining.add(questionsByCategory[catId]![catIndices[i]++]);
        }
      }
      // シャッフルして追加（カテゴリの偏りを減らす）
      remaining.shuffle(_rng);
      for (final q in remaining) {
        if (orderedQuestions.length >= 9) break;
        orderedQuestions.add(q);
      }
    }

    // 全質問数(9未満)ですべて出題（残りは未回答として扱う）
    // ゲーム状態リセット
    _comboCount = 0;
    _previousAnswerIsCorrect = false;
    _maxWrongCombo = 0;
    _maxCorrectCombo = 0;
    _currentLevel = 3;
    _timeRemaining = const Duration(seconds: overallGameDurationSeconds);
    _answers = [];
    _result = null;
    _answeredPositions = {};
    _shownQuestionCount = orderedQuestions.length; // 出題数を記録

    // 最初の9問を出題（元のAndroidアプリのNUMBER_OF_QUESTIONS=9に合わせる）
    // 問題数(9)と全問題リスト(_questions)を保存して、回答後の再生成で使う
    _questionPool = orderedQuestions.take(9).toList();
    // 最初の1問を設定してから桃を生成
    _currentQuestion = _questionPool[0];
    _regeneratePeachesForNewQuestion();
    notifyListeners();

    // READY ステップから開始
    _status = GameScreenStatus.ready;
    _readyTimer = Duration.zero;
    notifyListeners();
  }

  /// 問題プール（出題対象の最大9問）— startGame() で設定される
  List<Question> _questionPool = [];

  /// 桃の配置を再生成する（元のAndroidアプリのupdateQuestionData()と同様）
  void _regeneratePeachesForNewQuestion() {
    // _currentQuestion は tapPeach() で既に設定済み
    final question = _currentQuestion!;

    // 正解の位置をランダムに決める（元のAndroidアプリ: randomGenerator.nextInt(numberOfQuestions)）
    final correctPosition = _rng.nextInt(9);

    // 回答テキストを作成：1つ正解 + 8つの選択肢
    // answerOptions は [correctAnswer, hint1, hint2, hint3] の4要素
    final answerTexts = List<String>.filled(9, '');
    answerTexts[correctPosition] = question.correctAnswer;

    final answerOptions = question.answerOptions; // 4つ [正解, hint1, hint2, hint3]

    int optionIdx = 0;
    for (int i = 0; i < 9; i++) {
      if (i == correctPosition) continue;
      // answerOptions[0]は正解なので、インデックス1から開始（ヒントのみを配置）
      final optionSourceIndex = optionIdx + 1;
      if (optionSourceIndex < answerOptions.length) {
        answerTexts[i] = answerOptions[optionSourceIndex];
        optionIdx++;
      } else {
        // 選択肢が足りない場合はヒントの末尾から先頭までループ（元のAndroidアプリの動作と同様）
        final loopedIndex = 1 + (optionIdx % (answerOptions.length - 1));
        answerTexts[i] = answerOptions[loopedIndex];
        optionIdx++;
      }
    }

    // 不正解テキストだけをシャッフルして残りの8箇所に配置（正解の位置は固定）
    final wrongAnswerPositions = <int>[];
    for (int i = 0; i < 9; i++) {
      if (i != correctPosition) {
        wrongAnswerPositions.add(i);
      }
    }

    // 不正解テキストをシャッフルして配置
    final wrongAnswerTexts = <String>[];
    for (int i = 0; i < 9; i++) {
      if (i != correctPosition) {
        wrongAnswerTexts.add(answerTexts[i]);
      }
    }
    wrongAnswerTexts.shuffle(_rng);

    final cells = List<PeachCellState>.filled(9, PeachCellState.empty);

    for (int i = 0; i < wrongAnswerPositions.length && i < wrongAnswerTexts.length; i++) {
      cells[wrongAnswerPositions[i]] = PeachCellState(
        isAnswered: null,
        answerText: wrongAnswerTexts[i],
        isCorrect: false,
      );
    }

    // 正解セル（正解テキストを正しい位置に固定）
    cells[correctPosition] = PeachCellState(
      isAnswered: null,
      answerText: question.correctAnswer,
      isCorrect: true,
    );

    _peachCells = cells;
    notifyListeners();
  }

  /// 桃をタップしたときの回答処理（元のAndroidアプリのMoleGameDrawerと同様）
  void tapPeach(int index) {
    if (_status != GameScreenStatus.playing) return;
    if (index < 0 || index >= 9) return;
    if (_peachCells[index].isAnswered != null) return; // 既に回答済み

    final cell = _peachCells[index];
    final isCorrect = cell.isCorrect;

    // 回答結果を記録
    _updateAnswerStatus(isCorrect);

    _answers.add(GameAnswer(
      question: _currentQuestion!,
      selectedAnswer: cell.answerText,
      isCorrect: isCorrect,
      answerTime: Duration.zero,
      answeredAt: DateTime.now(),
      category: _currentQuestion!.category,
    ));

    // この桃を回答済みとしてマーク
    _peachCells[index] = PeachCellState(
      isAnswered: isCorrect,
      answerText: cell.answerText,
      isCorrect: cell.isCorrect,
    );
    _answeredPositions.add(index);
    notifyListeners();

    // 元のAndroidアプリと同様に、回答後に○×表示 → 少し待ってから再生成
    Future.delayed(const Duration(milliseconds: 500), () {
      if (_status != GameScreenStatus.playing) return;

      final totalQuestions = _questionPool.length;

      if (_answers.length < totalQuestions) {
        // 次の問題に切り替え（ラウンドロビン）
        final nextQIdx = _answers.length % totalQuestions;
        _currentQuestion = _questionPool[nextQIdx];

        // 新しい桃の配置を再生成する（既存の桃は上書きされるため、クリア不要）
        _regeneratePeachesForNewQuestion();
      } else {
        // 全問題終了（残りの未回答も不正解として追加）
        finishGame();
      }
    });
  }

  /// 回答ステータスを更新（元のAndroidアプリのコマシステムに従う）
  void _updateAnswerStatus(bool isCorrect) {
    if (_previousAnswerIsCorrect == false && !isCorrect) {
      // 間違いが連続した
      _comboCount = _comboCount + 1;
      if (_maxWrongCombo < _comboCount) {
        _maxWrongCombo = _comboCount;
      }
      // レベルを上げる（最大9）
      if (_currentLevel < 9) {
        _currentLevel = _currentLevel + 1;
      }
    } else if (_previousAnswerIsCorrect == true && isCorrect) {
      // 正解が連続した
      _comboCount = _comboCount + 1;
      if (_maxCorrectCombo < _comboCount) {
        _maxCorrectCombo = _comboCount;
      }
      // レベルを下げる（最小0）
      if (_currentLevel > 0) {
        _currentLevel = _currentLevel - 1;
      }
    } else {
      // 切り替わった場合、コンボリセット
      _comboCount = 0;
      _currentLevel = isCorrect ? 3 : 4;
    }

    _previousAnswerIsCorrect = isCorrect;
    notifyListeners();
  }

  /// ゲームを終了する
  void finishGame() {
    // 実際に出題された質問の数だけ回答を確保する。
    // 既に回答済み: _answers.length 件（index 0 ~ _answers.length - 1）
    // 未回答の質問: index _answers.length ~ _shownQuestionCount - 1
    for (int i = _answers.length; i < _shownQuestionCount; i++) {
      final q = _questionPool[i];
      _answers.add(GameAnswer(
        question: q,
        selectedAnswer: '',
        isCorrect: false,
        answerTime: Duration.zero,
        answeredAt: DateTime.now(),
        category: q.category,
      ));
    }

    // カテゴリ別スコアを計算（全カテゴリ0の場合も考慮）
    Map<int, double> categoryScores = {};
    for (final catId in Category.categoryIds) {
      categoryScores[catId] = 0.0;
    }

    if (_answers.isNotEmpty) {
      final accuracy = GameLogic.getCategoryAccuracy(_answers);
      categoryScores.addAll(accuracy);
    }

    // レベル計算（タイムアウトを含む正答率）— 元のAndroidアプリのcalculateGameResultLevel()に従う
    int level = 9; // 全問不正解の場合
    if (_answers.isNotEmpty) {
      final correctCount = _answers.where((a) => a.isCorrect).length;
      final totalQuestions = _answers.length;
      final rate = (correctCount / totalQuestions);

      if (rate < 0.1) level = 9;
      else if (rate < 0.15) level = 8;
      else if (rate < 0.2) level = 7;
      else if (rate < 0.3) level = 6;
      else if (rate < 0.4) level = 5;
      else if (rate < 0.6) level = 4;
      else if (rate < 0.7) level = 3;
      else if (rate < 0.8) level = 2;
      else if (rate < 0.95) level = 1;
      else level = 0;
    }

    _result = GameResult(
      level: level,
      categoryScores: categoryScores,
      answers: List.from(_answers),
    );

    _status = GameScreenStatus.finished;
    notifyListeners();
  }

  /// タイマーを進める（毎秒呼ばれる）— 全体タイマー
  void advanceTimer() {
    if (_status != GameScreenStatus.playing) return;

    final seconds = _timeRemaining.inSeconds - 1;
    if (seconds <= 0) {
      _timeRemaining = Duration.zero;
      finishGame();
    } else {
      _timeRemaining = Duration(seconds: seconds);
      notifyListeners();
    }
  }

  /// アップデートタイマー（READY/GO ステップ用）
  void updateTimers() {
    if (_status == GameScreenStatus.ready) {
      // READY → GO 遷移チェック（1.5秒後）
      _readyTimer += const Duration(milliseconds: 100);
      if (_readyTimer >= showTitleMs) {
        _status = GameScreenStatus.go;
        _readyTimer = Duration.zero;
        notifyListeners();
      }
    } else if (_status == GameScreenStatus.go) {
      // GO → PLAYING 遷移チェック（0.75秒後）
      _readyTimer += const Duration(milliseconds: 100);
      if (_readyTimer >= showReadyMs) {
        _status = GameScreenStatus.playing;
        _timeRemaining = const Duration(seconds: overallGameDurationSeconds);
        notifyListeners();
      }
    }
  }

  /// ゲームをリセットする（タイトル画面に戻る）
  void resetGame() {
    _status = GameScreenStatus.idle;
    _questions = [];
    _questionPool = [];
    _currentQuestion = null;
    _peachCells = List.filled(9, PeachCellState.empty);
    _timeRemaining = const Duration(seconds: overallGameDurationSeconds);
    _answers = [];
    _result = null;
    _shownQuestionCount = 0;
    notifyListeners();
  }

  /// カテゴリ別のスコアを取得する
  Map<int, double> getCategoryScores() {
    if (_result != null) {
      return _result!.categoryScores;
    }
    final scores = <int, double>{};
    for (final catId in Category.categoryIds) {
      scores[catId] = 0.0;
    }
    return scores;
  }

  /// レーダーチャート用のデータを取得する
  List<double> getRadarChartData() {
    if (_result != null) {
      return GameLogic.getRadarChartData(_result!.categoryScores);
    }
    return [0.0, 0.0, 0.0, 0.0];
  }

  final Random _rng = Random();
}