import 'dart:convert';
import 'package:flutter/material.dart';
import '../../models/question.dart';
import '../../services/question_management_service.dart';

/// 問題データ管理画面（CSVインポート/JSONエクスポート対応）
class QuestionManagementScreen extends StatefulWidget {
  const QuestionManagementScreen({super.key});

  @override
  State<QuestionManagementScreen> createState() => _QuestionManagementScreenState();
}

class _QuestionManagementScreenState extends State<QuestionManagementScreen> {
  final QuestionManagementService _service = QuestionManagementService();
  List<Question> _questions = [];
  bool _isLoading = true;
  String? _csvError;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    
    try {
      final data = await _service.loadInitialData();
      if (data['questions'] is List) {
        setState(() {
          _questions = (data['questions'] as List).map((json) => Question.fromJson(json)).toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _csvError = 'データ形式が不正です';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _csvError = 'データ読み込みエラー: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('問題データ管理'),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'JSONエクスポート',
            onPressed: _exportJson,
          ),
          IconButton(
            icon: const Icon(Icons.file_upload_outlined),
            tooltip: 'CSVインポート',
            onPressed: _importCsv,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _csvError != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red.shade400),
                      const SizedBox(height: 16),
                      Text(_csvError!, style: TextStyle(color: Colors.red)),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _loadInitialData,
                        child: const Text('再読み込み'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // サマリーバー
                    Container(
                      padding: const EdgeInsets.all(16),
                      color: Colors.orange.shade50,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildSummaryItem('合計問題数', '${_questions.length}問'),
                          ...Category.values.map((cat) => _buildCategorySummary(cat)),
                        ],
                      ),
                    ),

                    // 問題一覧
                    Expanded(child: _buildQuestionList()),
                  ],
                ),
    );
  }

  Widget _buildSummaryItem(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }

  Widget _buildCategorySummary(Category cat) {
    final count = _questions.where((q) => q.category == cat.id).length;
    return Column(
      children: [
        Text('$count問', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        Text(cat.displayName, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }

  Widget _buildQuestionList() {
    return ListView.builder(
      itemCount: _questions.length,
      itemBuilder: (context, index) {
        final question = _questions[index];
        return ListTile(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.orange.shade100,
            ),
            child: Center(child: Text('${question.id}', style: const TextStyle(fontWeight: FontWeight.bold))),
          ),
          title: Text(question.questionText),
          subtitle: Text('正解: ${question.correctAnswer} | カテゴリ: ${question.categoryInfo.displayName}'),
          trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
        );
      },
    );
  }

  Future<void> _importCsv() async {
    final csvContent = '''
# CSVインポートテストデータ（1行目）
1,1,"テスト問題1","岡山県","岡山市","岡山駅","犬島"
2,3,"テスト問題2","きび団子","みそ餅","いなり寿司","おはぎ"
''';

    try {
      final data = _service.importFromCsv(csvContent);
      if (data['questions'] is List) {
        setState(() {
          _questions = (data['questions'] as List).map((json) => Question.fromJson(json)).toList();
          _csvError = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSVインポート成功: ${_questions.length}問読み込みました')),
        );
      }
    } catch (e) {
      setState(() => _csvError = 'CSVインポートエラー: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CSVインポート失敗: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _exportJson() async {
    if (_questions.isEmpty) return;

    final jsonOutput = JsonEncoder.withIndent('  ').convert({
      'questions': _questions.map((q) => q.toJson()).toList(),
      'metadata': {
        'version': 1,
        'totalQuestions': _questions.length,
      },
    });

    // JSON出力をダイアログで表示（簡易エクスポート）
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('JSONエクスポート'),
        content: SingleChildScrollView(
          child: SelectableText(jsonOutput, style: TextStyle(fontSize: 12)),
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
}