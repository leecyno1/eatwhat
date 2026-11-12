import 'package:eatwhat_app/v2/core/theme/app_theme_controller.dart';
import 'package:eatwhat_app/v2/core/theme/theme_skins.dart';
import 'package:eatwhat_app/v2/features/home/widgets/home_storefront.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 输入槽（忌口/想吃）的底色必须跟随当前皮肤的 elevated 面，而不是被钉死在
///  legacy 米白/墨夜常量上——否则深色皮肤的槽底会塌到页面背景色，和框体错位。
void main() {
  tearDown(() {
    AppThemeController.mode.value = AppThemeMode.cream;
  });

  Future<void> pumpStorefront(WidgetTester tester) async {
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
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
  }

  Color wellBaseColor(WidgetTester tester) {
    final container = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('home-composer-dialog')),
    );
    final decoration = container.decoration! as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;
    return gradient.colors.last;
  }

  testWidgets('墨夜输入槽底色落在 elevated 面而非页面背景', (tester) async {
    AppThemeController.mode.value = AppThemeMode.dark;
    await pumpStorefront(tester);

    expect(wellBaseColor(tester), ThemeSkins.dark.elevated);
    expect(wellBaseColor(tester), isNot(ThemeSkins.dark.base));
  });

  testWidgets('米白输入槽底色保持 elevated 面（与旧常量一致）', (tester) async {
    AppThemeController.mode.value = AppThemeMode.cream;
    await pumpStorefront(tester);

    expect(wellBaseColor(tester), ThemeSkins.cream.elevated);
  });
}
