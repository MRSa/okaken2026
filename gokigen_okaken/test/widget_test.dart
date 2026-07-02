import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import '../lib/blocs/game_bloc.dart';
import '../lib/screens/home/home_screen.dart';

void main() {
  testWidgets('HomeScreen renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => GameBloc()),
        ],
        child: MaterialApp(home: const HomeScreen()),
      ),
    );

    // タイトル「桃太郎からの挑戦状」が表示されていることを確認
    expect(find.text('桃太郎からの挑戦状'), findsOneWidget);
  });
}