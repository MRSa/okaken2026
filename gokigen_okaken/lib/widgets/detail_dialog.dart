import 'package:flutter/material.dart';
import '../models/question.dart';

/// 回答詳細ダイアログ（Android版の DetailDialog.java に相当）
class DetailDialog extends StatelessWidget {
  final GameAnswer answer;

  const DetailDialog({super.key, required this.answer});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(
            answer.isCorrect ? Icons.check_circle : Icons.cancel,
            color: answer.isCorrect ? Colors.green : Colors.red,
            size: 28,
          ),
          const SizedBox(width: 8),
          Text('回答詳細'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // カテゴリ
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(Icons.category, size: 16, color: Colors.grey.shade700),
                  const SizedBox(width: 4),
                  Text('カテゴリ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  Text(answer.question.questionText, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                ],
              ),
            ),
            const Divider(height: 16),
            // 回答内容
            _buildDetailRow(
              icon: Icons.edit,
              label: 'あなたの回答',
              value: answer.selectedAnswer,
              isCorrect: answer.isCorrect,
            ),
            const SizedBox(height: 8),
            // 正解
            if (answer.question.correctAnswer.isNotEmpty)
              _buildDetailRow(
                icon: Icons.verified,
                label: '正解',
                value: answer.question.correctAnswer,
                isCorrect: true,
              ),
            const SizedBox(height: 8),
            // 回答時間
            if (answer.answerTime.inSeconds > 0) ...[
              _buildDetailRow(
                icon: Icons.timer_outlined,
                label: '回答時間',
                value: '${answer.answerTime.inMilliseconds / 1000}秒',
                isCorrect: null,
              ),
              const SizedBox(height: 8),
            ],
            // 問題詳細
            if (answer.question.detail.isNotEmpty) ...[
              _buildDetailRow(
                icon: Icons.info_outline,
                label: '詳細',
                value: answer.question.detail,
                isCorrect: null,
              ),
              const SizedBox(height: 8),
            ],
            // オプションURL
            if (answer.question.optionUrl.isNotEmpty) ...[
              _buildDetailRow(
                icon: Icons.link,
                label: '参考リンク',
                value: answer.question.optionUrl,
                isCorrect: null,
                isLink: true,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('閉じる'),
        ),
      ],
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    bool? isCorrect,
    bool isLink = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade700),
        const SizedBox(width: 4),
        Text('$label', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        Expanded(
          child: isLink
              ? InkWell(
                  onTap: () {
                    // URL タップ時の処理（必要に応じてリンクブラウザを起動）
                  },
                  child: Text(
                    value,
                    style: TextStyle(fontSize: 12, color: Colors.blue),
                    overflow: TextOverflow.ellipsis,
                  ),
                )
              : Text(
                  value,
                  style: TextStyle(
                    fontSize: 13,
                    color: isCorrect == true
                        ? Colors.green.shade700
                        : isCorrect == false
                            ? Colors.red.shade700
                            : Colors.black87,
                  ),
                ),
        ),
      ],
    );
  }
}