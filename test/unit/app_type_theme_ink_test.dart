import 'package:eatwhat_app/v2/core/theme/app_theme_controller.dart';
import 'package:eatwhat_app/v2/core/theme/app_tokens.dart';
import 'package:eatwhat_app/v2/core/theme/theme_skins.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 回归：AppType 的语义文字颜色必须随当前主题实时重解析。
///
/// 历史缺陷：AppType 用静态字段缓存 TextStyle，颜色在首次访问时被冻结，
/// 之后切换深/浅主题文字仍停留在启动皮肤的墨色，导致「字体颜色被覆盖」。
void main() {
  tearDown(() {
    AppThemeController.mode.value = AppThemeMode.cream;
  });

  test('AppType 标题墨色随主题切换实时重解析', () {
    AppThemeController.mode.value = AppThemeMode.cream;
    final creamInk = AppType.display.color;
    expect(creamInk, ThemeSkins.cream.ink);

    AppThemeController.mode.value = AppThemeMode.neon;
    final neonInk = AppType.display.color;
    expect(neonInk, ThemeSkins.neon.ink);
    expect(neonInk, isNot(creamInk), reason: '切到夜场后标题墨色必须翻转');

    AppThemeController.mode.value = AppThemeMode.celadon;
    expect(AppType.title.color, ThemeSkins.celadon.ink);
    expect(AppType.section.color, ThemeSkins.celadon.ink);
  });

  test('AppType 正文/标签次级墨色随主题切换实时重解析', () {
    AppThemeController.mode.value = AppThemeMode.cream;
    expect(AppType.body.color, ThemeSkins.cream.muted);
    expect(AppType.label.color, ThemeSkins.cream.muted);
    expect(AppType.microLabel.color, ThemeSkins.cream.muted);

    AppThemeController.mode.value = AppThemeMode.rosegold;
    expect(AppType.body.color, ThemeSkins.rosegold.muted);
    expect(AppType.label.color, ThemeSkins.rosegold.muted);
    expect(AppType.microLabel.color, ThemeSkins.rosegold.muted);
  });

  test('AppType 字号/字重/行高等度量保持不变', () {
    expect(AppType.display.fontSize, 32);
    expect(AppType.display.fontWeight, FontWeight.w900);
    expect(AppType.title.fontSize, 24);
    expect(AppType.section.fontSize, 18);
    expect(AppType.body.fontSize, 14);
    expect(AppType.body.height, 1.45);
    expect(AppType.label.fontSize, 12);
    expect(AppType.microLabel.fontSize, 11);
    expect(AppType.microLabel.letterSpacing, 1.2);
  });
}
