import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/question.dart';

/// 問題データのレポジトリ（アセットJSONファイルから読み込む）
class QuestionRepository {
  static const String _assetPath = 'assets/data/questions.json';

  /// JSONファイルから全問題データをロードする
  Future<List<Question>> loadQuestions() async {
    final jsonString = await rootBundle.loadString(_assetPath);
    final Map<String, dynamic> jsonData = json.decode(jsonString) as Map<String, dynamic>;
    
    // アセットJSONのquestions配列から読み込む
    List<dynamic> questionsJson = jsonData['questions'] as List;
    return questionsJson.map((json) => Question.fromJson(json)).toList();
  }

  /// JSONファイルからメタデータをロードする
  Future<Map<String, dynamic>> loadMetadata() async {
    final jsonString = await rootBundle.loadString(_assetPath);
    final Map<String, dynamic> jsonData = json.decode(jsonString) as Map<String, dynamic>;
    
    return jsonData['metadata'] as Map<String, dynamic>? ?? {};
  }

  /// カテゴリIDでフィルタリングした問題を取得する
  Future<List<Question>> loadQuestionsByCategory(int categoryId) async {
    final allQuestions = await loadQuestions();
    return allQuestions.where((q) => q.category == categoryId).toList();
  }

  /// 指定された問題IDの問題を取得する
  Future<Question?> loadQuestionById(int id) async {
    final questions = await loadQuestions();
    try {
      return questions.firstWhere((q) => q.id == id);
    } catch (e) {
      return null;
    }
  }

  /// JSONファイルから全問題データとメタデータをロードする
  Future<Map<String, dynamic>> loadFullData() async {
    final jsonString = await rootBundle.loadString(_assetPath);
    return json.decode(jsonString) as Map<String, dynamic>;
  }
}