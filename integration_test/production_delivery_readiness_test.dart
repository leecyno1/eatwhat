import 'package:eatwhat_app/core/config/env_config.dart';
import 'package:eatwhat_app/v2/core/data/models/recipe_model.dart';
import 'package:eatwhat_app/v2/core/external/platform/platform_types.dart';
import 'package:eatwhat_app/v2/features/execution/meituan_menu_builder_page.dart';
import 'package:eatwhat_app/v2/features/execution/widgets/execution_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// 生产代理语义的外卖就绪度测试：直连真实 EatWhat 代理后端。
///
/// 与 meituan_delivery_flow_test.dart（本地 mock 全链路）互补：
/// 这里验证客户端配置生效、外卖入口可达，以及美团接口权限未开通时
/// （failCode 11005 → meituan_permission_denied）页面诚实呈现审核中
/// 状态、可重试且不卡死。权限获批后该断言自动让位给真实门店列表。
Future<void> main() async {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  await EnvConfig.init();
  final proxyConfigured = EnvConfig.executionProxyBaseUrl.trim().isNotEmpty;

  testWidgets(
    '生产代理语义：外卖入口可达，审核中状态诚实呈现且可重试',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MeituanMenuBuilderPage(
            intent: const ExecutionIntent(
              recipe: RecipeModel(
                id: 'production-readiness',
                name: '麻婆豆腐',
                description: '麻辣下饭',
              ),
              pairings: [],
              sourceTags: ['麻辣', '热菜', '下饭'],
              preferredPath: ExecutionPath.delivery,
            ),
            locationResolver: () async =>
                const GeoPoint(latitude: 29.735952, longitude: 95.369826),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('生成外卖菜单'), findsOneWidget);
      expect(find.text('外卖服务暂未接入'), findsNothing);

      final reviewState = find.text('吃什么的美团接口仍在审核中');
      final merchantList = find.text('匹配到的门店');
      expect(
        reviewState.evaluate().isNotEmpty || merchantList.evaluate().isNotEmpty,
        isTrue,
        reason: '门店搜索应落在“审核中诚实提示”或“真实门店列表”之一，而不是卡死或原始异常',
      );

      if (reviewState.evaluate().isNotEmpty) {
        expect(find.byType(ExecutionUnavailableState), findsOneWidget);
        expect(find.text('重试'), findsOneWidget);
        await tester.tap(find.text('重试'));
        await tester.pumpAndSettle();
        expect(find.text('吃什么的美团接口仍在审核中'), findsOneWidget);
      }
    },
    skip: !proxyConfigured,
  );
}
