import 'package:eatwhat_app/v2/features/home/widgets/home_storefront.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 多人忌口/想吃入口是可选的：提供回调时才显示人物图标，不提供时保持
/// 旧布局（冰箱 + 语音两个图标），不破坏既有构造调用。
void main() {
  Future<void> pumpStorefront(
    WidgetTester tester, {
    VoidCallback? onMultiRequirement,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeStorefront(
            stage: const ColoredBox(color: Color(0xFFDDDDDD)),
            selectionCount: 0,
            canGenerate: true,
            onGenerate: () {},
            requirementController: TextEditingController(),
            requirementFocusNode: FocusNode(),
            isListening: false,
            onPantry: () {},
            onVoiceStart: () {},
            onVoiceEnd: () {},
            onSubmitted: () {},
            onMultiRequirement: onMultiRequirement,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }

  testWidgets('提供回调时显示多人入口并可点击', (tester) async {
    var tapped = false;
    await pumpStorefront(tester, onMultiRequirement: () => tapped = true);

    final entry = find.byKey(const ValueKey('home-multi-req-entry'));
    expect(entry, findsOneWidget);
    await tester.tap(entry);
    expect(tapped, isTrue);
  });

  testWidgets('不提供回调时不显示多人入口（向后兼容）', (tester) async {
    await pumpStorefront(tester);
    expect(find.byKey(const ValueKey('home-multi-req-entry')), findsNothing);
  });
}
