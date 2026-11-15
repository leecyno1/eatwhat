import 'package:eatwhat_app/v2/core/theme/app_theme_controller.dart';
import 'package:eatwhat_app/v2/core/theme/fluid_theme.dart';
import 'package:eatwhat_app/v2/core/theme/theme_skins.dart';
import 'package:flutter_test/flutter_test.dart';

/// 每套主题都要定义对应的字体，并由 FluidTheme 分发到 Material 文本。
/// 字体走平台系统字族 + 跨平台回退，不新增打包字体文件（包体不变）。
void main() {
  tearDown(() {
    AppThemeController.mode.value = AppThemeMode.cream;
  });

  test('每套皮肤都声明非空字体与跨平台回退', () {
    for (final skin in ThemeSkins.all) {
      expect(skin.fontFamily, isNotEmpty, reason: skin.id);
      expect(skin.fontFamilyFallback, isNotEmpty, reason: skin.id);
      // 回退链末端必须落到通用字族，保证 Android/Web 不缺字。
      expect(
        skin.fontFamilyFallback.last,
        anyOf('sans-serif', 'serif'),
        reason: skin.id,
      );
    }
  });

  test('古典审美用衬线/楷书，现代审美用无衬线', () {
    expect(ThemeSkins.celadon.fontFamily, 'Songti SC'); // 青瓷宋韵 → 宋体
    expect(ThemeSkins.ukiyoe.fontFamily, 'Songti SC'); // 浮世绘 → 明朝体
    expect(ThemeSkins.lacquer.fontFamily, 'Kaiti SC'); // 朱漆金缮 → 楷书
    expect(ThemeSkins.dunhuang.fontFamily, 'Kaiti SC'); // 敦煌壁画 → 楷书
    expect(ThemeSkins.cream.fontFamily, '.SF Pro Text'); // 米白 → 干净无衬线
    expect(ThemeSkins.dark.fontFamily, '.SF Pro Text'); // 墨夜 → 干净无衬线
  });

  test('FluidTheme 把当前皮肤字体分发到标题与正文', () {
    AppThemeController.mode.value = AppThemeMode.celadon;
    final celadon = FluidTheme.lightTheme;
    expect(celadon.textTheme.displayLarge?.fontFamily, 'Songti SC');
    expect(celadon.textTheme.bodyLarge?.fontFamily, 'Songti SC');
    expect(celadon.textTheme.bodyMedium?.fontFamily, 'Songti SC');

    AppThemeController.mode.value = AppThemeMode.lacquer;
    expect(
        FluidTheme.lightTheme.textTheme.displayLarge?.fontFamily, 'Kaiti SC');
  });

  test('墨夜保持干净无衬线，不强制宋体/苹方为主字族', () {
    AppThemeController.mode.value = AppThemeMode.dark;
    final dark = FluidTheme.darkTheme;
    expect(dark.textTheme.displayLarge?.fontFamily, isNot('Songti SC'));
    expect(dark.textTheme.bodyLarge?.fontFamily, isNot('PingFang SC'));
    expect(dark.textTheme.bodyLarge?.fontFamily, '.SF Pro Text');
  });
}
