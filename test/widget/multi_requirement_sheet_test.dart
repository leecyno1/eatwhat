import 'package:eatwhat_app/v2/features/home/controllers/multi_requirement_composer.dart';
import 'package:eatwhat_app/v2/features/home/widgets/multi_requirement_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpSheet(
    WidgetTester tester, {
    required ValueChanged<MultiRequirementResult> onConfirm,
    List<MultiRequirementEntry> initialEntries = const [],
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MultiRequirementSheet(
            onConfirm: onConfirm,
            initialEntries: initialEntries,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }

  testWidgets('默认两行，各自填写忌口/想吃后合成共餐约束', (tester) async {
    MultiRequirementResult? captured;
    await pumpSheet(tester, onConfirm: (r) => captured = r);

    expect(find.byKey(const ValueKey('multi-req-dislikes-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('multi-req-dislikes-1')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('multi-req-dislikes-0')),
      '牛肉',
    );
    await tester.enterText(
      find.byKey(const ValueKey('multi-req-wants-0')),
      '面条',
    );
    await tester.enterText(
      find.byKey(const ValueKey('multi-req-dislikes-1')),
      '香菜',
    );
    await tester.tap(find.byKey(const ValueKey('multi-req-confirm')));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.dislikes, ['牛肉', '香菜']);
    expect(captured!.wants, ['面条']);
    expect(captured!.partySize, 2);
  });

  testWidgets('加一个人增加一行', (tester) async {
    await pumpSheet(tester, onConfirm: (_) {});
    expect(find.byKey(const ValueKey('multi-req-dislikes-2')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('multi-req-add-person')));
    await tester.pump();

    expect(find.byKey(const ValueKey('multi-req-dislikes-2')), findsOneWidget);
  });

  testWidgets('移除一个人减少一行', (tester) async {
    await pumpSheet(tester, onConfirm: (_) {});
    expect(find.byKey(const ValueKey('multi-req-dislikes-1')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('multi-req-remove-1')));
    await tester.pump();

    expect(find.byKey(const ValueKey('multi-req-dislikes-1')), findsNothing);
  });

  testWidgets('初始条目回填到输入框，便于再次编辑', (tester) async {
    await pumpSheet(
      tester,
      onConfirm: (_) {},
      initialEntries: const [
        MultiRequirementEntry(dislikes: '花生', wants: '米饭'),
      ],
    );

    final dislikes = tester.widget<TextField>(
      find.byKey(const ValueKey('multi-req-dislikes-0')),
    );
    final wants = tester.widget<TextField>(
      find.byKey(const ValueKey('multi-req-wants-0')),
    );
    expect(dislikes.controller!.text, '花生');
    expect(wants.controller!.text, '米饭');
  });
}
