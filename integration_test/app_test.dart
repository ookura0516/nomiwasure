import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:nomiwasure/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    // 毎回まっさらな状態から検証する。
    final dir = await getDatabasesPath();
    await deleteDatabase(p.join(dir, 'nomiwasure.db'));
  });

  testWidgets('お薬登録 → 今日 → 服薬記録 → カレンダー の一連の流れ',
      (tester) async {
    // オンボーディングは飛ばして本体から起動（通知許可ダイアログを避ける）。
    await tester.pumpWidget(const NomiwasureApp(onboardingDone: true));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // 初期は「今日のお薬」が空。
    expect(find.text('お薬がまだありません'), findsOneWidget);

    // 「おくすり」タブへ。
    await tester.tap(find.text('おくすり'));
    await tester.pumpAndSettle();
    expect(find.text('お薬が登録されていません'), findsOneWidget);

    // 追加 FAB。
    await tester.tap(find.text('追加'));
    await tester.pumpAndSettle();
    expect(find.text('お薬を登録'), findsOneWidget);

    // 名前を入力。
    await tester.enterText(find.byKey(const Key('nameField')), 'テスト薬A');
    await tester.pumpAndSettle();

    // 既定の 08:00 が時刻チップとして入っているはず。
    expect(find.widgetWithText(Chip, '08:00'), findsOneWidget);

    // 残量フィールドまでスクロールして入力。
    final listFinder = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
        find.byKey(const Key('stockField')), 120,
        scrollable: listFinder);
    await tester.enterText(find.byKey(const Key('stockField')), '10');
    await tester.pumpAndSettle();

    // 登録ボタンまでスクロールして登録。
    await tester.scrollUntilVisible(
        find.byKey(const Key('saveMedicineButton')), 120,
        scrollable: listFinder);
    await tester.tap(find.byKey(const Key('saveMedicineButton')));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // 一覧にカードが表示される。
    expect(find.text('テスト薬A'), findsWidgets);

    // 「今日」タブへ。
    await tester.tap(find.text('今日'));
    await tester.pumpAndSettle();

    // 進捗カードと服薬対象が出る。
    expect(find.text('あと 1 回'), findsOneWidget);
    expect(find.text('飲んだ'), findsOneWidget);

    // 「飲んだ」を記録。
    await tester.tap(find.text('飲んだ'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // すべて飲み終えた表示に変わる。
    expect(find.text('すべて飲み終えました！'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);

    // カレンダータブで記録が見える。
    await tester.tap(find.text('カレンダー'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('テスト薬A'), findsWidgets);
    expect(find.textContaining('服用'), findsWidgets);
  });
}
