/// 問題カテゴリ定義
class Category {
  final int id;
  final String nameJa;
  final String nameEn;

  const Category({required this.id, required this.nameJa, required this.nameEn});

  static const List<Category> values = [
    Category(id: 1, nameJa: '土地', nameEn: 'Place'),
    Category(id: 2, nameJa: '人物', nameEn: 'Person'),
    Category(id: 3, nameJa: '食べ物', nameEn: 'Food'),
    Category(id: 4, nameJa: '銘品その他', nameEn: 'Famous thing'),
  ];

  static const List<int> categoryIds = [1, 2, 3, 4];

  String get displayName {
    return nameJa; // デフォルトは日本語名
  }
}

/// モバイルゲームの問題データモデル（JSON/アセット用）
class Question {
  final int id;
  final int category;
  final String questionText;
  final String correctAnswer;
  final List<String> hints;
  final String detail;
  final String optionUrl;

  const Question({
    required this.id,
    required this.category,
    required this.questionText,
    required this.correctAnswer,
    required this.hints,
    this.detail = '',
    this.optionUrl = '',
  });

  /// JSONからQuestionオブジェクトを生成
  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as int,
      category: json['category'] as int,
      questionText: json['questionText'] as String,
      correctAnswer: json['correctAnswer'] as String,
      hints: (json['hints'] as List).cast<String>(),
      detail: json['detail'] as String? ?? '',
      optionUrl: json['optionUrl'] as String? ?? '',
    );
  }

  /// JSON形式に変換
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      'questionText': questionText,
      'correctAnswer': correctAnswer,
      'hints': hints,
      'detail': detail,
      'optionUrl': optionUrl,
    };
  }

  Question copyWith({
    int? id,
    int? category,
    String? questionText,
    String? correctAnswer,
    List<String>? hints,
    String? detail,
    String? optionUrl,
  }) {
    return Question(
      id: id ?? this.id,
      category: category ?? this.category,
      questionText: questionText ?? this.questionText,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      hints: hints ?? this.hints,
      detail: detail ?? this.detail,
      optionUrl: optionUrl ?? this.optionUrl,
    );
  }

  int get hintCount => hints.length;

  Category get categoryInfo {
    return Category.values.firstWhere((c) => c.id == category);
  }

  /// 選択肢リストを取得する（correctAnswer が最初の要素、残りは hints）
  List<String> get answerOptions {
    final options = [correctAnswer, ...hints];
    // 4つに満たなければ空文字で埋める
    while (options.length < 4) {
      options.add('');
    }
    return options.take(4).toList();
  }

  /// JSONからQuestionオブジェクトを生成（既存のJSON形式に対応）
  factory Question.fromJsonV2(Map<String, dynamic> json) {
    // hints から distractor 用の選択肢を構築
    final hints = (json['hints'] as List?)?.cast<String>() ?? [];
    return Question(
      id: json['id'] as int,
      category: json['category'] as int,
      questionText: json['questionText'] as String? ?? '',
      correctAnswer: json['correctAnswer'] as String? ?? '',
      hints: hints,
      detail: json['detail'] as String? ?? '',
      optionUrl: json['optionUrl'] as String? ?? '',
    );
  }
}

/// モバイルゲームの回答データモデル（ゲーム終了時）
class GameAnswer {
  final Question question;
  final String selectedAnswer;
  final bool isCorrect;
  final Duration answerTime;
  final DateTime answeredAt;
  final int category;

  const GameAnswer({
    required this.question,
    required this.selectedAnswer,
    required this.isCorrect,
    required this.answerTime,
    required this.answeredAt,
    required this.category,
  });

  /// JSONからGameAnswerを生成
  factory GameAnswer.fromJson(Map<String, dynamic> json) {
    final question = Question.fromJson(json['question'] as Map<String, dynamic>);
    return GameAnswer(
      question: question,
      selectedAnswer: json['selectedAnswer'] as String,
      isCorrect: json['isCorrect'] as bool,
      answerTime: Duration(milliseconds: json['answerTimeMs'] as int),
      answeredAt: DateTime.fromMillisecondsSinceEpoch(
        json['answeredAt'] as int,
      ),
      category: question.category,
    );
  }

  /// JSON形式に変換
  Map<String, dynamic> toJson() {
    return {
      'question': question.toJson(),
      'selectedAnswer': selectedAnswer,
      'isCorrect': isCorrect,
      'answerTimeMs': answerTime.inMilliseconds,
      'answeredAt': answeredAt.millisecondsSinceEpoch,
    };
  }
}

/// ゲーム結果（スコア計算用）
class GameResult {
  final int level;
  final Map<int, double> categoryScores; // カテゴリID -> スコア(0.0〜1.0)
  final List<GameAnswer> answers;

  const GameResult({
    required this.level,
    required this.categoryScores,
    required this.answers,
  });
}