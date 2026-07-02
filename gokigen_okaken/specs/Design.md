# 桃太郎からの挑戦状（Gokigen Okaken）詳細設計書

## 1. ドキュメント情報

| 項目 | 内容 |
|------|------|
| 文書名 | 詳細設計書 |
| プロジェクト名 | gokigen_okaken（Flutter移植版） |
| バージョン | 1.0.0 |
| 作成日 | 2026-06-29 |

## 2. アーキテクチャ

### 2.1 全体構成図

```
┌─────────────────────────────────────────────────┐
│                    OkakenApp                     │
│  (MaterialApp / MultiProvider)                   │
├─────────────┬──────────────┬────────────────────┤
│  HomeScreen │ GameScreen   │ ResultScreen       │
│  (Stateless)│ (StatefulWidget)│ (Stateless)      │
├─────────────┴──────────────┴────────────────────┤
│              GameBloc (ChangeNotifier)            │
│  ┌─────────────────────────────────────────┐    │
│  │ 状態: status, questions, timeRemaining   │    │
│  │ 操作: startGame(), submitAnswer()        │    │
│  │         finishGame(), resetGame()        │    │
│  └─────────────────────────────────────────┘    │
├─────────────────────────────────────────────────┤
│              QuestionRepository                  │
│  ┌─────────────────────────────────────────┐    │
│  │ loadQuestions() → List<Question>        │    │
│  │ loadMetadata() → Map<String, dynamic>   │    │
│  └─────────────────────────────────────────┘    │
├─────────────────────────────────────────────────┤
│                 QuestionManagementService         │
│  ┌─────────────────────────────────────────┐    │
│  │ importFromCsv() → Map<String, dynamic>  │    │
│  │ exportToJson() → String                  │    │
│  └─────────────────────────────────────────┘    │
├─────────────────────────────────────────────────┤
│                    GameLogic                     │
│  ┌─────────────────────────────────────────┐    │
│  │ calculateResult()                        │    │
│  │ getCategoryAccuracy()                    │    │
│  │ getResultMessage()                       │    │
│  └─────────────────────────────────────────┘    │
├─────────────────────────────────────────────────┤
│            データ層 (JSONファイル)                │
│  assets/data/questions.json                     │
└─────────────────────────────────────────────────┘
```

### 2.2 レイヤー構成

| レイヤー | 責任 | 対応クラス/ファイル |
|----------|------|---------------------|
| **UI層** | 画面表示、ユーザー入力処理 | `screens/home/`, `screens/game/`, `screens/result/` |
| **状態管理層** | ゲーム状態の一元管理 | `blocs/game_bloc.dart` |
| **ビジネスロジック層** | スコア計算、レベル判定 | `services/game_logic.dart` |
| **データアクセス層** | JSONファイルからのデータ読み込み | `repositories/question_repository.dart` |
| **モデル層** | データ構造の定義 | `models/question.dart` |

## 3. データ設計

### 3.1 データモデル

#### Question（問題）
```dart
class Question {
  final int id;              // 問題ID
  final int category;        // カテゴリ番号 (1-4)
  final String questionText; // 問題文
  final String correctAnswer; // 正解
  final List<String> hints;  // ヒント一覧（最大4個）
  final String detail;       // 詳細情報
  final String optionUrl;    // 参考URL
}
```

#### GameAnswer（回答）
```dart
class GameAnswer {
  final Question question;   // 問題
  final String selectedAnswer; // 選択した答え
  final bool isCorrect;      // 正解判定
  final Duration answerTime; // 回答にかかった時間
  final DateTime answeredAt; // 回答日時
}
```

#### GameResult（結果）
```dart
class GameResult {
  final int level;                    // レベル (0-9)
  final Map<int, double> categoryScores; // カテゴリ別スコア (カテゴリID → 正解率)
  final List<GameAnswer> answers;     // 回答一覧
}
```

#### Category（カテゴリ）
```dart
class Category {
  static const values = [
    Category(id: 1, nameJa: '土地', nameEn: 'Place'),
    Category(id: 2, nameJa: '人物', nameEn: 'Person'),
    Category(id: 3, nameJa: '食べ物', nameEn: 'Food'),
    Category(id: 4, nameJa: '銘品その他', nameEn: 'Famous thing'),
  ];
}
```

### 3.2 データ永続化

| 項目 | 内容 |
|------|------|
| ストレージ形式 | JSONファイル（アセット） |
| ファイルパス | `assets/data/questions.json` |
| 読み込み方法 | `flutter/services.dart` の `rootBundle.loadString()` |
| 更新方法 | CSVインポートで一時メモリ上に変換、JSONエクスポートで確認表示 |

### 3.3 JSONデータ構造（questions.json）
```json
{
  "questions": [
    {
      "id": 1,
      "category": 1,
      "questionText": "岡山にある島だよ。",
      "correctAnswer": "犬島",
      "hints": ["直島", "鬼ヶ島", "女木島"],
      "detail": "",
      "optionUrl": ""
    }
  ],
  "metadata": {
    "version": 1,
    "totalQuestions": 101,
    "categories": [
      {"id": 1, "name_ja": "土地", "name_en": "Place"},
      ...
    ]
  }
}
```

## 4. 画面設計

### 4.1 ホーム画面（HomeScreen）

#### 4.1.1 画面遷移図
```
[ホーム画面] ──(ゲーム開始)──→ [ゲーム画面] ──(終了)──→ [結果画面]
     │                              │                        │
     ├──(問題管理)────────────────→ [問題管理画面]           │
     │                                                              │
     ←────────────────────────────────────────────────────────────┘
```

#### 4.1.2 コンポーネント構成
| Widget名 | 役割 | 配置位置 |
|----------|------|---------|
| `Container` (gradient) | グラデーション背景 | Scaffold.body |
| `_buildHeader()` | ヘッダー（情報ボタン、言語切替） | SafeArea内上部 |
| `Column` (中央) | ももたろアイコン + タイトル | 画面中央部 |
| `_buildButtons()` | ボタン群（開始、操作方法、問題管理） | 画面下部 |

### 4.2 ゲーム画面（GameScreen）

#### 4.2.1 ステート遷移図
```
[Idle] ──(startGameFromReady)──→ [Playing] ──(finishGame)──→ [Finished]
   │                                │                              │
   │←──────── (resetGame) ←────────┘                              │
   │                                                                 │
   └──── (showInstructions) → [Instruction Mode]                    │
                                      │                             │
                                      └──── (nextInstruction) ──────┘
```

#### 4.2.2 ステート定義
| ステート | 説明 | 表示内容 |
|----------|------|---------|
| `idle` | ゲーム準備中 | ローディングスピナー |
| `ready` | 準備確認画面 | 「準備はいい？」+ スタートボタン |
| `playing` | ゲームプレイ中 | 桃グリッド + タイマー + スコア |
| `finished` | ゲーム終了 | 結果画面への遷移 |

#### 4.2.3 桃グリッド設計（3×4）
- **サイズ**: 横3列 × 縦4行 = 12個のセル
- **各セル**: 桃型円形ボタン（アイコン + 問題ID番号）
- **選択状態**: 現在選択中の桃をオレンジ色でハイライト
- **タップ動作**: セルタップ → 問題詳細表示 → 選択肢から回答

### 4.3 結果画面（ResultScreen）

#### 4.3.1 コンポーネント構成
| Widget名 | 役割 | 表示内容 |
|----------|------|---------|
| `_buildTopBar()` | アクションバー | 戻るボタン、共有ボタン |
| `_buildRadarChart()` | レーダーチャート | カテゴリ別スコア可視化 |
| `_buildScoreSummary()` | スコアサマリー | レベル + 正解数 + メッセージ |
| `_buildCategoryDetails()` | カテゴリ詳細 | プログレスバー表示 |
| `_buildAnswerList()` | 回答一覧 | 全問題の回答状況 |

### 4.4 レーダーチャート設計（RadarChartPainter）

#### 4.4.1 描画仕様
- **形状**: 正4角形（正方形を45度回転させた菱形）
- **軸数**: 4本（各カテゴリ1本）
- **グリッド**: 5段階（20%, 40%, 60%, 80%, 100%）
- **データ表示**: オレンジ色の半透明ポリゴン
- **ラベル**: カテゴリ名を軸の外側に配置

#### 4.4.2 座標計算式
```dart
// カテゴリiの角度（上方向から時計回り、-90度開始）
angle = -π/2 + i × (2π / numAxes)

// データポイント座標
x = centerX + radius * score * cos(angle)
y = centerY + radius * score * sin(angle)
```

## 5. ロジック設計

### 5.1 ゲームロジック（GameLogic）

#### 5.1.1 レベル計算アルゴリズム
```dart
int calculateLevel(double correctRate):
  if (correctRate >= 1.0) → Level 9
  else if (correctRate >= 0.85) → Level 8
  else if (correctRate >= 0.75) → Level 7
  else if (correctRate >= 0.65) → Level 6
  else if (correctRate >= 0.55) → Level 5
  else if (correctRate >= 0.45) → Level 4
  else if (correctRate >= 0.35) → Level 3
  else if (correctRate >= 0.25) → Level 2
  else if (correctRate >= 0.15) → Level 1
  else → Level 0
```

#### 5.1.2 カテゴリ別スコア計算
```dart
Map<int, double> getCategoryAccuracy(List<GameAnswer> answers):
  for each category in [1, 2, 3, 4]:
    correctCount = count where answer.isCorrect AND question.category == categoryId
    totalCount = count where question.category == categoryId
    if (totalCount > 0):
      accuracy[categoryId] = correctCount / totalCount
    else:
      accuracy[categoryId] = 0.0
```

### 5.2 ゲームフロー（詳細）

#### 5.2.1 ゲーム開始フロー
```
1. ホーム画面で「ゲーム開始」ボタンタップ
   ↓
2. GameBloc.startGame() 呼出
   - JSONファイルから全問題ロード
   - 問題をシャッフル
   - スtatusを idle に設定
   ↓
3. ゲーム画面に遷移（Consumer<GameBloc>）
   - idle状態 → ローディング表示
   ↓
4. ロード完了後、説明画面を表示
   - showInstructions() で最初のステップを表示
   ↓
5. ユーザーが「次へ」をタップ
   - nextInstruction() で次のステップへ
   - 6ステップ終了 → ready状態に遷移
   ↓
6. 「準備はいい？」確認画面でスタートボタンタップ
   - startGameFromReady() でplaying状態に遷移
   - タイマー起動（25秒カウントダウン）
```

#### 5.2.2 ゲームプレイフロー
```
1. 桃グリッドから問題を選択
   ↓
2. 回答オーバーレイ表示（問題文 + 4つの選択肢）
   ↓
3. 選択肢をタップして回答
   - submitAnswer(selectedAnswer, answerTime) 呼出
   - 正解判定: selectedAnswer == question.correctAnswer
   - GameAnswerオブジェクト生成・蓄積
   ↓
4. 次の問題へ自動遷移（現在の桃グリッドから）
   ↓
5. タイマー切れ または 全問題解答 → finishGame()
```

#### 5.2.3 ゲーム終了フロー
```
1. finishGame() 呼出
   - カテゴリ別スコア計算
   - レベル判定
   - GameResultオブジェクト生成
   ↓
2. statusを finished に設定
   ↓
3. Consumer<GameBloc> が結果画面を再描画
   ↓
4. ユーザーが操作 → 結果画面で表示
```

### 5.3 CSVインポートロジック（QuestionManagementService）

#### 5.3.1 CSVフォーマット
```csv
# コメント行はスキップされる
ID,カテゴリ番号,問題文,"選択肢1","選択肢2","選択肢3",正解
```

#### 5.3.2 パースアルゴリズム
```dart
importFromCsv(csvContent):
  lines = csvContent.split('\n')
  for each line in lines:
    if (line is comment || empty) → skip
    fields = parseCsvLine(line)  // ダブルクォート対応
    if (fields.length >= 8):
      question = csvRowToQuestion(fields)
      questions.add(question)
```

## 6. 状態管理設計（GameBloc）

### 6.1 状態定義
| 状態変数 | 型 | 初期値 | 説明 |
|----------|-----|--------|------|
| `_status` | GameScreenStatus | idle | ゲーム画面の状態 |
| `_questions` | List<Question> | [] | 全問題リスト（シャッフル済み） |
| `_currentQuestionIndex` | int | 0 | 現在選択中の問題インデックス |
| `_timeRemaining` | Duration | 25秒 | タイマー残り時間 |
| `_answers` | List<GameAnswer> | [] | 回答履歴 |
| `_result` | GameResult? | null | ゲーム結果（終了時） |

### 6.2 状態遷移表
| トリガー | 現在の状態 | 次の状態 | 操作内容 |
|----------|-----------|---------|---------|
| startGame() | idle | idle | 問題ロード + シャッフル |
| startGameFromReady() | ready | playing | タイマー開始 |
| submitAnswer() | playing | playing/finished | 回答処理 + 次の問題 or 終了 |
| advanceTimer() | playing | playing/finished | タイマー更新 + 切れ時終了 |
| finishGame() | playing | finished | スコア計算 + 結果生成 |
| resetGame() | any | idle | 全状態リセット |

## 7. ローカライズ設計

### 7.1 ローカライズファイル構成
```
lib/l10n/
├── app_ja.arb    # 日本語翻訳（デフォルト）
└── app_en.arb    # 英語翻訳
```

### 7.2 翻訳キー一覧
| キー | 日本語 | 英語 |
|------|--------|------|
| `appTitle` | 桃太郎からの挑戦状 | Okaken - Okayama Quiz Game |
| `game_score` | スコア： | Score: |
| `result_title` | 結果 | Result |
| `gameInstruction_001` | こんにちは！ももたろだよ... | Hello! I'm MOMOTARO... |

### 7.3 AppLocalizations実装
- `_localizedStrings` マップに各言語の翻訳を保持
- `translate(key, locale)` で指定言語から文字列を取得
- デフォルトは日本語、英語切替で `loadEnglish()` を呼出

## 8. テスト設計

### 8.1 テスト構成
| テストファイル | テスト対象 | テスト数 |
|---------------|-----------|---------|
| `game_logic_test.dart` | GameLogic, Question, GameAnswer | 12件 |

### 8.2 テストケース一覧
| グループ | テスト名 | 期待値 |
|----------|---------|--------|
| GameLogic | calculateResult - 全問正解 | レベル9、スコア100% |
| GameLogic | calculateResult - 全問不正解 | レベル0 |
| GameLogic | calculateResult - 空リスト | レベル0 |
| GameLogic | getCategoryAccuracy | カテゴリ別正解率 |
| GameLogic | getRadarChartData | 4要素のデータ配列 |
| GameLogic | getResultMessage | レベル別メッセージ |
| Question | fromJson/toJson/copyWith/categoryInfo/hintCount | モデル操作正常性 |
| GameAnswer | fromJson/toJson | シリアライズ/デシリアライズ |

## 9. 依存パッケージ一覧

| パッケージ | バージョン | 用途 |
|-----------|-----------|------|
| `flutter` | SDK | フレームワーク |
| `provider` | ^6.1.5+1 | 状態管理（ChangeNotifier） |
| `csv` | ^7.2.0 | CSVファイル処理 |
| `path_provider` | ^2.1.6 | パス取得 |

## 10. 変更履歴

| 版数 | 日付 | 変更内容 | 担当 |
|------|------|---------|------|
| 1.0.0 | 2026-06-29 | 初版作成 | Cline |