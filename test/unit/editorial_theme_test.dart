import 'package:eatwhat_app/v2/core/theme/app_colors.dart';
import 'package:eatwhat_app/v2/core/theme/app_theme_controller.dart';
import 'package:eatwhat_app/v2/core/theme/app_tokens.dart';
import 'package:eatwhat_app/v2/core/theme/fluid_theme.dart';
import 'package:eatwhat_app/v2/core/theme/theme_skins.dart';
import 'package:eatwhat_app/v2/features/home/widgets/floating_editorial_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dark stage keeps the surface language', () {
    final theme = FluidTheme.darkTheme;

    expect(theme.scaffoldBackgroundColor, AppColors.darkBackground);
    expect(theme.colorScheme.primary, AppPalette.accentDark);
    expect(theme.colorScheme.surface, AppPalette.nightPanel);
    expect(AppSurfaces.glass.a, lessThan(1));
    expect(AppSurfaces.glassSoft.a, lessThan(1));
  });

  testWidgets('garden palette background keeps the floating motion composition',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: FloatingEditorialBackground(),
        ),
      ),
    );

    final background = find.byKey(
      const ValueKey('warm-palette-motion-background'),
    );
    expect(background, findsOneWidget);
    expect(tester.widget(background), isA<Stack>());
    expect(
      find.ancestor(of: background, matching: find.byType(AnimatedBuilder)),
      findsAtLeastNWidgets(1),
    );
  });

  testWidgets('动态背景底色跟随当前皮肤，不再固定苔绿', (tester) async {
    // 回归：isCream 分支曾对所有浅色皮肤硬编码旧 garden 苔绿，导致
    // 朱漆/青瓷等皮肤的去堂食页仍是绿色。底色须取当前皮肤的 base。
    AppThemeController.mode.value = AppThemeMode.lacquer;
    addTearDown(() => AppThemeController.mode.value = AppThemeMode.cream);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: FloatingEditorialBackground()),
      ),
    );
    await tester.pump();

    final stack = tester.widget<Stack>(
      find.byKey(const ValueKey('warm-palette-motion-background')),
    );
    final base = stack.children.first as DecoratedBox;
    final gradient =
        (base.decoration as BoxDecoration).gradient! as LinearGradient;

    expect(gradient.colors.first, ThemeSkins.lacquer.base);
    expect(gradient.colors.first, isNot(const Color(0xFFF9FCF7)));
  });
}
