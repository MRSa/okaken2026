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
│  │ analysisResult()                         │    │
│  │ getRadarChartData()                      │    │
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
  final int category;        // カテゴリ番号（直接参照用）
}
```

#### GameResult（結果）
```dart
class GameResult {
  final int level;                    // レベル (0-9) ※0=最高性能、9=最低性能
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

  static const List<int> categoryIds = [1, 2, 3, 4];
}
```

#### PeachCellState（桃グリッドの状態）
```dart
class PeachCellState {
  final bool? isAnswered;   // null=未回答, true=正解, false=不正解
  final String answerText;  // 表示された回答テキスト
  final bool isCorrect;     // これが正解かどうか

  static const PeachCellState empty = PeachCellState(isAnswered: null, answerText: '', isCorrect: false);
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
     ├──(認証後)────────────────────→ [問題管理画面]           │
     │                                                              │
     ←────────────────────────────────────────────────────────────┘
```

#### 4.1.2 コンポーネント構成
| Widget名 | 役割 | 配置位置 |
|----------|------|---------|
| `Container` (gradient) | グラデーション背景（オレンジ→白→ブルー） | Scaffold.body |
| `_buildHeader()` | ヘッダー（情報ボタン、言語切替） | SafeArea内上部 |
| `Column` (中央) | ももたろアイコン + タイトル | 画面中央部 |
| `_buildButtons()` | ボタン群（開始、操作方法、問題管理） | 画面下部 |

### 4.2 ゲーム画面（GameScreen）

#### 4.2.1 ステート遷移図
```
[Idle] ──(startGame)──→ [Ready] ──(1.5秒後)──→ [Go] ──(0.75秒後)──→ [Playing] ──(finishGame)──→ [Finished]
   │                          │                     │                      │                              │
   │←──────── (resetGame) ←──┘                     │                      │                              │
   │                                                 │                      │                              │
   └──── (showInstructions) → [Instruction Mode]     │                      │                              │
                                        │             │                      │                              │
                                        └─────────────┘                      │
                                                                             │
                                                                             └──→ (resetGame) ←── [Finished]
```

#### 4.2.2 ステート定義
| ステート | 説明 | 表示内容 |
|----------|------|---------|
| `idle` | ゲーム準備中 | ローディングスピナー |
| `ready` | 準備確認画面（READY） | 「準備はいい？」+ スタートボタン（1.5秒後にGOに自動遷移） |
| `go` | GO表示中 | 「いくよ！」表示（0.75秒後にPLAYINGに自動遷移） |
| `playing` | ゲームプレイ中 | 桃グリッド + タイマー + スコア |
| `finished` | ゲーム終了 | 結果画面への遷移 |

#### 4.2.3 桃グリッド設計（3×3）
- **サイズ**: 横3列 × 縦3行 = 9個のセル
- **各セル**: 桃型円形ボタン（アイコン + 問題ID番号）
- **選択状態**: 現在選択中の桃をオレンジ色でハイライト
- **タップ動作**: セルタップ → 正解判定 → ○×表示（500ms）→ 次の問題へ自動遷移

##### 桃グリッド配置ロジック
1. `_currentQuestion.correctAnswer` をランダムな位置に配置（正解セル）
2. `answerOptions[1..4]`（ヒント3つ）を残り8箇所にシャッフルして配置
3. 選択肢が足りない場合はヒントの末尾から先頭までループ

#### 4.2.4 問題プール管理
- **出題数**: 最大9問（既存Androidアプリ準拠: `NUMBER_OF_QUESTIONS=9`）
- **シャッフル方法**: カテゴリごとに独立に250回シャッフル
- **出題順序**: ラウンドロビン方式で交互に出題（各カテゴリから順番に取り出す）
- **未回答処理**: 全問題解答後、残りの未回答も不正解として追加

### 4.3 結果画面（ResultScreen）

#### 4.3.1 コンポーネント構成
| Widget名 | 役割 | 表示内容 |
|----------|------|---------|
| `_buildTopBar()` | アクションバー | 戻るボタン、共有ボタン |
| `_buildRadarChart()` | レーダーチャート | カテゴリ別スコア可視化 |
| `_buildScoreSummary()` | スコアサマリー | レベル + 正解数 + メッセージ |
| `_buildCategoryDetails()` | カテゴリ詳細 | プログレスバー表示 |
| `_buildAnswerList()` | 回答一覧 | 全問題の回答状況（○×表示） |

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

#### 5.1.1 レベル計算アルゴリズム（既存Androidアプリ準拠）

**注意**: プログラム上、レベル番号は逆転している。レベル0が最高性能、レベル9が最低性能を表す。

```dart
int calculateLevel(double correctRate):
  if (correctRate < 0.1) → Level 9
  else if (correctRate < 0.15) → Level 8
  else if (correctRate < 0.2) → Level 7
  else if (correctRate < 0.3) → Level 6
  else if (correctRate < 0.4) → Level 5
  else if (correctRate < 0.6) → Level 4
  else if (correctRate < 0.7) → Level 3
  else if (correctRate < 0.8) → Level 2
  else if (correctRate < 0.95) → Level 1
  else → Level 0
```

##### レベル計算表（プログラム動作に基づく）
| 正解率 | レベル | 説明 |
|--------|--------|------|
| 100% (=1.0) | 0 | 最高レベル（満点） |
| 95〜99% (≥0.95) | 1 | ほぼ完璧 |
| 85〜94% (≥0.85) | 2 | とても良い |
| 75〜84% (≥0.75) | 3 | 良い |
| 65〜74% (≥0.65) | 4 | まあまあのレベル |
| 60〜64% (≥0.6) | 5 | 少し下がる |
| 55〜59% (≥0.55) | 6 | 中級者 |
| 50〜54% (≥0.5) | 7 | もう少し |
| 45〜49% (≥0.45) | 8 | 頑張ろう |
| 0〜44% (<0.45) | 9 | 最低レベル（全問不正解時） |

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

#### 5.1.3 コマシステム（連続正解/不正合判定）
```dart
void updateAnswerStatus(bool isCorrect):
  if (previousAnswerIsCorrect == false && !isCorrect):
    // 間違いが連続した
    comboCount++
    maxWrongCombo = max(maxWrongCombo, comboCount)
    currentLevel = min(9, currentLevel + 1)

  else if (previousAnswerIsCorrect == true && isCorrect):
    // 正解が連続した
    comboCount++
    maxCorrectCombo = max(maxCorrectCombo, comboCount)
    currentLevel = max(0, currentLevel - 1)

  else:
    // 切り替わった場合、コンボリセット
    comboCount = 0
    currentLevel = isCorrect ? 3 : 4

  previousAnswerIsCorrect = isCorrect
```

##### コマシステム関連変数
| 変数名 | 型 | 説明 |
|--------|-----|------|
| `_comboCount` | int | 現在の連続正解/不正解カウント |
| `_previousAnswerIsCorrect` | bool | 前問が正解だったかどうか |
| `_maxWrongCombo` | int | 最大連続不正解数（記録用） |
| `_maxCorrectCombo` | int | 最大連続正解数（記録用） |
| `_currentLevel` | int | 現在のレベル（0〜9、初期値: 3） |

#### 5.1.4 結果メッセージ分析（analysisResult）
```dart
String analysisResult({
  required List<double> scores,           // [全体スコア, カテゴリ1, カテゴリ2, カテゴリ3, カテゴリ4]
  required Map<String, String> resultMessages, // result_summary_XX → メッセージ
  required Map<int, String> categoryLabels,    // カテゴリID → ラベル名
}):

  // スコア閾値に基づいて result_summary のリソースキーを決定（0.00〜0.995、32段階）
  // 最大・最小のカテゴリスコアを取得し、差が0.1以下の場合バランス判定
  // 最小カテゴリが0.40未満 → 弱い分野メッセージ追加
  // 最大カテゴリが0.99超 → 得意な分野メッセージ追加
```

### 5.2 ゲームフロー（詳細）

#### 5.2.1 ゲーム開始フロー
```
1. ホーム画面で「ゲーム開始」ボタンタップ
   ↓
2. GameBloc.startGame() 呼出（非同期処理）
   - JSONファイルから全問題ロード
   - カテゴリ別に問題を分類
   - カテゴリごとにシャッフル（250回）
   - ラウンドロビン方式で最大9問を交互に出題
   - _questionPool に出題対象の質問を保存
   - status を ready に設定
   ↓
3. ゲーム画面に遷移（Consumer<GameBloc>）
   - ready状態 → 「準備はいい？」表示
   ↓
4. updateTimers() で100msごとにタイマー更新
   - READY → GO 遷移: 1.5秒後
   - GO → PLAYING 遷移: 0.75秒後（合計2.25秒）
   ↓
5. playing状態になるとゲーム開始
   - タイマー起動（25秒カウントダウン）
```

#### 5.2.2 ゲームプレイフロー
```
1. 桃グリッドから問題を選択（9個の桃からタップ）
   ↓
2. tapPeach(index) を呼出
   - indexが未回答か確認（_answeredPositionsに含まれていないか）
   - _status == playing か確認
   ↓
3. 正解判定: cell.isCorrect == true ? → 正解、false → 不正合
   - _updateAnswerStatus(isCorrect) でコマシステム更新
   - GameAnswerオブジェクト生成・蓄積（answerTime=Duration.zero）
   - この桃を回答済みとしてマーク（_answeredPositions.add）
   ↓
4. ○×表示（500ms間）
   ↓
5. 次の問題へ自動遷移（ラウンドロビン方式）
   - 回答済み数 < 出題数 → _currentQuestion を次の質問に設定し桃グリッド再生成
   - 回答済み数 >= 出題数 → finishGame() を呼出
```

#### 5.2.3 ゲーム終了フロー
```
1. finishGame() 呼出（タイムアップ or 全問題解答時）
   - 未回答の質問も不正解として追加（_shownQuestionCountまで）
   - カテゴリ別スコア計算
   - レベル判定（正答率に基づく）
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
| `_questions` | List<Question> | [] | 全問題リスト（データベースから取得） |
| `_questionPool` | List<Question> | [] | 出題対象の最大9問 |
| `_currentQuestion` | Question? | null | 現在出題中の1つのQuestion |
| `_peachCells` | List<PeachCellState> | 9個の空セル | 各桃セルの状態（3×3グリッド） |
| `_timeRemaining` | Duration | 25秒 | タイマー残り時間（全体タイマー） |
| `_answers` | List<GameAnswer> | [] | 回答履歴 |
| `_result` | GameResult? | null | ゲーム結果（終了時） |
| `_comboCount` | int | 0 | 現在のコンボカウント |
| `_previousAnswerIsCorrect` | bool | false | 前問が正解だったか |
| `_maxWrongCombo` | int | 0 | 最大連続不正解数 |
| `_maxCorrectCombo` | int | 0 | 最大連続正解数 |
| `_currentLevel` | int | 3 | 現在のレベル（0〜9） |
| `_shownQuestionCount` | int | 0 | 実際に出題した質問数 |
| `_answeredPositions` | Set<int> | {} | 回答済み桃の位置 |

### 6.2 タイマー定数
| 定数名 | 値 | 説明 |
|--------|-----|------|
| `overallGameDurationSeconds` | 25秒 | 全体タイマー（既存Androidアプリ準拠） |
| `perQuestionDurationSeconds` | 30秒 | 1問あたりの制限時間（定義あり、未使用） |
| `showTitleMs` | 1.5秒 | READY表示時間 |
| `showReadyMs` | 0.75秒 | GO表示時間 |

### 6.3 状態遷移表
| トリガー | 現在の状態 | 次の状態 | 操作内容 |
|----------|-----------|---------|---------|
| startGame() | idle | ready | 問題ロード + シャッフル + _questionPool設定 |
| updateTimers() | ready | go | タイマー1.5秒経過で自動遷移 |
| updateTimers() | go | playing | タイマー0.75秒経過で自動遷移 + 25秒タイマー起動 |
| tapPeach(index) | playing | playing/finished | 回答処理 + 次の問題 or finishGame() |
| advanceTimer() | playing | playing/finished | タイマー更新（1秒減算）+ 切れ時finishGame() |
| finishGame() | playing | finished | スコア計算 + 結果生成 |
| resetGame() | any | idle | 全状態リセット |

## 7. ローカライズ設計

### 7.1 ローカライズファイル構成
```
lib/
└── main.dart（AppLocalizations クラス内に実装）
    ├── loadJapanese()     # 日本語ローカライズデータ
    └── loadEnglish()      # 英語ローカライズデータ
```

### 7.2 翻訳キー一覧
| キー | 日本語 | 英語 |
|------|--------|------|
| `appTitle` | 桃太郎からの挑戦状 | Okaken - Okayama Quiz Game |
| `aboutApp` | アプリについて | About |
| `shareContent` | 共有… | Share... |
| `title_startInformation` | スタート！ | Touch screen to play! |
| `title_btnInstruction` | 操作方法 | Instructions |
| `game_readyInformation` | 準備はいい？ | Ready? |
| `game_goInformation` | いくよ！ | Go! |
| `game_finishInformation` | 終了！ | Finish! |
| `game_showDetailInformation` | もっと詳しく… | Details... |
| `game_score` | スコア： | Score: |
| `game_pts` | 点 | pts |
| `result_title` | 結果 | Result |
| `detail_answertime` | 回答時間： | Time to answer: |
| `detail_unit_answertime` | 秒 | sec |
| `detail_message_to_show` | ******** | ******** |
| `detail_message_url` | 参考URL： | Ref: |
| `detail_title_answertime` | 回答時間 | Time to answer |
| `gameInstruction_001` ~ `gameInstruction_007` | （日本語） | （英語） |
| `result_category_1` ~ `result_category_4` | カテゴリ名（日本語） | カテゴリ名（英語） |
| `result_category_weak` | については、ちょっと弱いようですね。 | is weak. |
| `result_category_better` | については、得意そうですね。 | is better. |
| `result_category_good` | については、完璧です！ | is the best. |
| `app_credit` | Gokigen Project... | Gokigen Project... |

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
| GameLogic | calculateResult - 全問正解 | レベル0、スコア100% |
| GameLogic | calculateResult - 全問不正解 | レベル9 |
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
| 1.1.0 | 2026-07-05 | プログラムとの差異修正: レベル計算ロジックの逆転、グリッドサイズ3×3化、コマシステム追加、READY/GOステップ追加、問題シャッフル方法変更、ローカライズ設計の詳細化、テスト期待値修正 | Cline |