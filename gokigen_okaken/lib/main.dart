import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'blocs/auth_bloc.dart';
import 'blocs/game_bloc.dart';
import 'screens/home/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OkakenApp());
}

class OkakenApp extends StatelessWidget {
  const OkakenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthBloc()),
        ChangeNotifierProvider(create: (_) => GameBloc()),
      ],
      child: MaterialApp(
        title: '桃太郎からの挑戦状',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ja'),
        supportedLocales: const [
          Locale('ja'),
          Locale('en'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          colorSchemeSeed: Colors.orange,
          useMaterial3: true,
          brightness: Brightness.light,
        ),
        darkTheme: ThemeData(
          colorSchemeSeed: Colors.orange,
          useMaterial3: true,
          brightness: Brightness.dark,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}

/// ローカライズ対応のためのヘルパー関数
class AppLocalizations {
  static final Map<String, Map<String, String>> _localizedStrings = {};

  /// 日本語ローカライズデータ
  static void loadJapanese() {
    _localizedStrings['ja'] = {
      'appTitle': '桃太郎からの挑戦状',
      'aboutApp': 'アプリについて',
      'shareContent': '共有…',
      'title_startInformation': 'スタート！',
      'title_btnInstruction': '操作方法',
      'game_readyInformation': '準備はいい？',
      'game_goInformation': 'いくよ！',
      'game_finishInformation': '終了！',
      'game_showDetailInformation': 'もっと詳しく…',
      'game_score': 'スコア：',
      'game_pts': '点',
      'result_title': '結果',
      'detail_answertime': '回答時間：',
      'detail_unit_answertime': '秒',
      'detail_message_to_show': '********',
      'detail_message_url': '参考URL：',
      'detail_title_answertime': '回答時間',
      'gameInstruction_001': 'こんにちは！ももたろだよ。このアプリを紹介するね。',
      'gameInstruction_002': '問題が表示されるから、岡山で最も関係の深い言葉をえらんでね。',
      'gameInstruction_003': '岡山で最も関係の深い言葉をえらぶんだよ。',
      'gameInstruction_004': '正解をえらんでね。',
      'gameInstruction_005': 'がんばって！',
      'gameInstruction_006': 'そのあと、あなたの岡山リョコウ結果を表示するよ！',
      'gameInstruction_007': 'いい結果を期待してるよ！',
      'result_category_1': '土地',
      'result_category_2': '人物',
      'result_category_3': '食べ物',
      'result_category_4': '銘品その他',
      'result_category_weak': 'が弱いよ。',
      'result_category_better': 'は↑の方がいいかもね。',
      'result_category_good': 'が最も得意だね！',
      'app_credit': 'Gokigen Project\nウェブサイト: "http://sfjp.jp/projects/gokigen/wiki/Okaken"',
    };
  }

  /// 英語ローカライズデータ
  static void loadEnglish() {
    _localizedStrings['en'] = {
      'appTitle': 'Okaken - Okayama Quiz Game',
      'aboutApp': 'About',
      'shareContent': 'Share...',
      'title_startInformation': 'Touch screen to play!',
      'title_btnInstruction': 'Instructions',
      'game_readyInformation': 'Ready?',
      'game_goInformation': 'Go!',
      'game_finishInformation': 'Finish!',
      'game_showDetailInformation': 'Details...',
      'game_score': 'Score: ',
      'game_pts': 'pts',
      'result_title': 'Result',
      'detail_answertime': 'Time to answer: ',
      'detail_unit_answertime': 'sec',
      'detail_message_to_show': '********',
      'detail_message_url': 'Ref:',
      'detail_title_answertime': 'Time to answer',
      'gameInstruction_001': "Hello! I'm MOMOTARO. Let me introduce this app.",
      'gameInstruction_002': 'Some words will appear, then you choose the most related word to Okayama.',
      'gameInstruction_003': 'Then you choose a most deep relationship word at OKAYAMA.',
      'gameInstruction_004': 'Please choice a correct answer.',
      'gameInstruction_005': 'Do your best!',
      'gameInstruction_006': "After that, I will show you your OKAYAMA-RYOKU!",
      'gameInstruction_007': 'Good luck!',
      'result_category_1': 'Place',
      'result_category_2': 'Person',
      'result_category_3': 'Food',
      'result_category_4': 'Famous thing',
      'result_category_weak': ' is weak.',
      'result_category_better': ' is better.',
      'result_category_good': ' is the best.',
      'app_credit': 'Gokigen Project\nWeb: "http://sfjp.jp/projects/gokigen/wiki/Okaken"',
    };
  }

  /// ローカライズされた文字列を取得する（デフォルトは日本語）
  static String translate(String key, {String locale = 'ja'}) {
    final strings = _localizedStrings[locale] ?? _localizedStrings['ja'];
    return strings?[key] ?? key;
  }

  /// ロケールを切り替える
  static void setLocale(String locale) {
    if (locale == 'en') {
      loadEnglish();
    } else {
      loadJapanese();
    }
  }
}