# 岡山旅行 - ももたろクイズゲーム (Flutter)

既存のAndroidアプリ「Okaken（おかけん）」をFlutterでリメイクしたクロスプラットフォームクイズゲームです。

## プロジェクト構造

```
gokigen_okaken/
├── lib/                          # アプリケーションソースコード
│   ├── main.dart                 # エントリポイント
│   ├── blocs/                    # 状態管理（BLoCパターン）
│   │   └── game_bloc.dart        # ゲームの状態管理
│   ├── models/                   # ドメインモデル
│   │   └── question.dart         # 問題データモデル
│   ├── repositories/             # データアクセス層
│   │   └── question_repository.dart  # 問題データの読み込み
│   ├── screens/                  # UI画面（Widget）
│   │   ├── home/home_screen.dart       # タイトル画面
│   │   ├── game/game_screen.dart       # ゲームプレイ画面
│   │   ├── result/result_screen.dart   # 結果画面
│   │   └── question_management/        # 問題管理画面
│   ├── services/                 # ビジネスロジック
│   │   └── game_logic.dart       # ゲームロジック（計算・評価）
│   └── l10n/                     # 国際化リソース
│       ├── app_ja.arb            # 日本語
│       └── app_en.arb            # 英語
├── test/                         # テストコード
│   ├── game_logic_test.dart      # ゲームロジックのユニットテスト
│   └── widget_test.dart          # ウィジェットテスト
├── assets/                       # アセット
│   └── data/
│       └── questions.json        # 問題データ（101問）
├── specs/                        # ドキュメント
│   ├── Specs.md                  # 機能仕様書
│   └── Design.md                 # 詳細設計書
├── pubspec.yaml                  # プロジェクト設定
└── README.md                     # このファイル
```

## 技術スタック

| 要素 | 使用技術 |
|------|----------|
| フレームワーク | Flutter (Dart) |
| 状態管理 | Provider + ChangeNotifier |
| データ層 | Repositoryパターン |
| UIアーキテクチャ | Widget + CustomPainter分離 |
| 国際化 | ARBファイル（ja/en） |
| 設計パターン | BLoC + Repository + Clean Architecture |

## 前提条件

- Flutter SDK >= 3.0.0
- Dart SDK >= 3.0.0
- Android Studio / VS Code with Flutter extensions

## セットアップ

```bash
# プロジェクトディレクトリに移動
cd gokigen_okaken

# 依存関係の取得
flutter pub get
```

## ビルド方法

### Windows (デスクトップ)
```bash
flutter build windows
# 実行: build/windows/x64/runner/Release/gokigen_okaken.exe
```

### Web
```bash
flutter build web
# 出力先: build/web/
```

### Android (APK)
```bash
flutter build apk --release
# 出力先: build/app/outputs/flutter-apk/app-release.apk
```

## テスト実行方法

### 全テスト実行
```bash
flutter test
```

### ユニットテストのみ
```bash
# ゲームロジックのテスト
flutter test test/game_logic_test.dart

# 認証コードのテスト
flutter test test/auth_service_test.dart
flutter test test/auth_bloc_test.dart
```

### ウィジェットテストのみ
```bash
flutter test test/widget_test.dart
```

### コード解析
```bash
flutter analyze
```

## 認証コードの設定

問題データ管理画面にアクセスするには、認証コードの入力が必要です。

### 認証コードの設定方法（環境変数）

開発時にのみ必要です。`OKAKEN_AUTH_CODE` 環境変数を設定してください。

```bash
# Windows (cmd)
set OKAKEN_AUTH_CODE=your_custom_code

# Windows (PowerShell)
$env:OKAKEN_AUTH_CODE="your_custom_code"

# macOS / Linux
export OKAKEN_AUTH_CODE=your_custom_code
```

### 実行例

```bash
# Windows PowerShell でカスタムコードを設定して実行
$env:OKAKEN_AUTH_CODE="my_secret_123"
flutter run -d windows
```

## 機能一覧

| # | 機能名 | 説明 | ステータス |
|---|--------|------|-----------|
| 1 | ゲーム開始 | ももたろクイズゲームを開始 | ✅ |
| 2 | 桃グリッド表示 | 3x4の桃型グリッドから問題選択 | ✅ |
| 3 | クイズ回答 | 4択問題に回答 | ✅ |
| 4 | タイマー機能 | 25秒制限タイマー | ✅ |
| 5 | カテゴリ別スコア | 土地・人物・食べ物・銘品のスコア計算 | ✅ |
| 6 | レーダーチャート | カテゴリ別レーダーチャート表示 | ✅ |
| 7 | ゲーム結果画面 | レベル・スコア・メッセージ表示 | ✅ |
| 8 | 問題データ管理 | JSONからの問題読み込み | ✅ |
| 9 | 国際化(ja/en) | 日本語/英語対応 | ✅ |

## ドキュメント

- [機能仕様書 (Specs.md)](specs/Specs.md) - アプリの機能一覧と要件
- [詳細設計書 (Design.md)](specs/Design.md) - アーキテクチャ、データ構造、API設計

## 開発者向け情報

### ゲームロジック（GameLogic）
ゲームの核心ロジックは `lib/services/game_logic.dart` に実装されています。UIから完全に分離されているため、ユニットテストが容易です。

- `calculateResult()`: 正解率からレベル(0-9)を計算
- `getCategoryAccuracy()`: カテゴリ別正解率を計算
- `getRadarChartData()`: レーダーチャートデータを生成
- `getResultMessage()`: レベルに応じたメッセージを取得
- `gameDurationSeconds = 25`: ゲーム時間（秒）

### 状態管理（GameBloc）
`lib/blocs/game_bloc.dart` でゲームの状態を管理しています。

- ゲーム開始・進行・終了のステートマシン
- タイマー制御
- 回答記録と結果計算

### 問題データ形式
`assets/data/questions.json`:
```json
{
  "id": "1",
  "question": "岡山県で最も関連性の高い言葉は？",
  "answer_0": "...",
  "answer_1": "...",
  "answer_2": "...",
  "answer_3": "...",
  "correctAnswer": "...",
  "detail": "...",
  "hints": ["..."],
  "category": 1,
  "questionText": "岡山県で最も関連性の高い言葉は？"
}
```

## ライセンス

元アプリ: [Gokigen Project](http://sfjp.jp/projects/gokigen/wiki/Okaken)