import 'dart:convert';
import '../models/question.dart';
import '../repositories/question_repository.dart';

/// 問題データ管理サービス（CSVインポート/JSONエクスポート対応）
class QuestionManagementService {
  final QuestionRepository _repository = QuestionRepository();

  /// アセットから初期データをロードする
  Future<Map<String, dynamic>> loadInitialData() async {
    return await _repository.loadFullData();
  }

  /// CSVファイル（文字列）をインポートしてJSONに変換する
  Map<String, dynamic> importFromCsv(String csvContent) {
    final lines = csvContent.split('\n').where((line) => line.trim().isNotEmpty).toList();
    
    if (lines.isEmpty) {
      throw FormatException('CSVファイルが空です');
    }

    final List<Question> questions = [];
    
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.startsWith('#') || line.isEmpty) continue; // コメント行をスキップ
      
      try {
        final fields = _parseCsvLine(line);
        if (fields.length >= 8) {
          questions.add(_csvRowToQuestion(i + 1, fields));
        }
      } catch (e) {
        // パースエラーは無視（既存アプリと同様）
      }
    }

    return {
      'questions': questions.map((q) => q.toJson()).toList(),
      'metadata': {
        'version': 1,
        'totalQuestions': questions.length,
        'importedFromCsv': true,
        'categories': [
          {'id': 1, 'name_ja': '土地', 'name_en': 'Place'},
          {'id': 2, 'name_ja': '人物', 'name_en': 'Person'},
          {'id': 3, 'name_ja': '食べ物', 'name_en': 'Food'},
          {'id': 4, 'name_ja': '銘品その他', 'name_en': 'Famous thing'},
        ],
      },
    };
  }

  /// CSVの1行をパースする（ダブルクォート対応）
  List<String> _parseCsvLine(String line) {
    final fields = <String>[];
    var current = '';
    bool inQuotes = false;
    
    for (var i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        inQuotes = !inQuotes;
      } else if (char == ',' && !inQuotes) {
        fields.add(current.trim());
        current = '';
      } else {
        current += char;
      }
    }
    fields.add(current.trim());
    
    return fields;
  }

  /// CSVの1行をQuestionオブジェクトに変換する
  Question _csvRowToQuestion(int index, List<String> fields) {
    final id = int.tryParse(fields[0]) ?? index;
    final category = int.tryParse(fields[1]) ?? 1;
    
    // hintsと正解の組み合わせから選択肢を構築
    var hintIndex = 3; // 4番目のフィールドが最初のヒント
    List<String> hints = [];
    
    while (hintIndex < fields.length - 1) {
      final hintText = fields[hintIndex].trim();
      if (hintText.isNotEmpty && !hintText.startsWith('http')) {
        hints.add(hintText);
        hintIndex++;
      } else {
        break;
      }
    }
    
    // 正解は最後の非URLフィールド
    String correctAnswer = '';
    for (var i = fields.length - 1; i >= 0; i--) {
      if (!fields[i].trim().startsWith('http')) {
        correctAnswer = fields[i].trim();
        break;
      }
    }
    
    // ヒントの数が不足している場合は、残りのフィールドをヒントとして追加
    while (hints.length < 4 && hintIndex < fields.length) {
      final field = fields[hintIndex].trim();
      if (!field.startsWith('http')) {
        hints.add(field);
      }
      hintIndex++;
    }

    return Question(
      id: id,
      category: category,
      questionText: fields[2],
      correctAnswer: correctAnswer,
      hints: hints.length >= 4 ? hints : [...hints, ...List.filled(4 - hints.length, '')],
      detail: '',
      optionUrl: '',
    );
  }

  /// JSON形式でエクスポートする（アセットJSON形式）
  String exportToJson(List<Question> questions) {
    final data = {
      'questions': questions.map((q) => q.toJson()).toList(),
      'metadata': {
        'version': 1,
        'totalQuestions': questions.length,
        'categories': [
          {'id': 1, 'name_ja': '土地', 'name_en': 'Place'},
          {'id': 2, 'name_ja': '人物', 'name_en': 'Person'},
          {'id': 3, 'name_ja': '食べ物', 'name_en': 'Food'},
          {'id': 4, 'name_ja': '銘品その他', 'name_en': 'Famous thing'},
        ],
      },
    };
    
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// JSON文字列からリストに変換する
  List<Question> questionsFromJsonString(String jsonString) {
    final data = json.decode(jsonString) as Map<String, dynamic>;
    if (data['questions'] is! List) return [];
    
    return (data['questions'] as List).map((json) => Question.fromJson(json)).toList();
  }

  /// CSVをインポートしてQuestionリストに変換する（簡易版）
  List<Question> importCsvToQuestions(String csvContent) {
    final data = importFromCsv(csvContent);
    return questionsFromJsonString(const JsonEncoder().convert(data));
  }
}