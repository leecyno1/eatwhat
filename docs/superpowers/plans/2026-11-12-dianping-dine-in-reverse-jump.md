# 菜品 → 大众点评餐厅反向跳转（路径 C · Phase 1）实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 结果页「去堂食」从盲跳改为进入结构化去堂食页（按菜名跳点评搜索/地图），去掉点评能力虚标，并以加法预留 Phase 2 真实 API 契约。

**Architecture:** 复用已建好的 DineInExecutionPage 与 buildDineInFallbacks；结果页堂食分支照外卖分支同构接线；DianpingProvider 能力矩阵 Phase 1 仅 navigation=true，使 matchDineIn 走诚实兜底；DineInMatchResult/Snapshot 加 dishes/source/linkTarget/fallbackUrl/capabilityReason/message（带默认值），_parseDineInMatch 解析就绪。Phase 2 真实适配器后置，界面零改动。

**Tech Stack:** Flutter 3.32 / Dart；flutter_test；TDD；Conventional Commits（中文）。

**约束:** 框架锁定，只接线+扩展，不重做 UI。**提交需用户显式授权**——本计划各 Task 的 commit 步骤先执行到「验证绿」，commit 统一悬挂待授权（用户未授权前不 git commit）。

**Spec:** docs/superpowers/specs/2026-11-12-dianping-dine-in-reverse-jump-design.md

---

## 文件结构

- Modify `lib/v2/core/external/platform/platform_types.dart`：新增 DineInDish；DineInMatchResult 加字段；DineInExecutionSnapshot 加 message。
- Modify `lib/v2/core/external/platform/execution_proxy_platform_provider.dart`：_parseDineInMatch 解析新字段。
- Modify `lib/v2/core/external/platform/providers/dianping_provider.dart`：能力矩阵去虚标。
- Modify `lib/v2/core/services/v2_execution_fallback_link_service.dart`：buildDineInFallbacks 去虚标 + source/linkTarget。
- Modify `lib/v2/core/services/v2_execution_service.dart`：matchDineIn 兜底补 message（与 delivery 对齐）。
- Modify `lib/v2/features/result/result_page.dart`：堂食分支接线 DineInExecutionPage。
- Modify `lib/v2/features/execution/execution_home_page.dart`：去堂食卡片 source-aware 标签 + dishes 渲染（最小扩展）。
- Test `test/unit/dianping_dine_in_contract_test.dart`（新建）：契约默认值 + 解析。
- Test `test/unit/v2_execution_service_test.dart`：补 source/能力断言。
- Test `test/widget/result_dine_in_navigation_test.dart`（新建）：结果页堂食→去堂食页。
- Test `test/widget/v2_execution_flow_test.dart`：补卡片标签/dishes 断言。

---

## Task 1: 契约类型扩展（DineInDish + DineInMatchResult + Snapshot.message）

**Files:**
- Modify: `lib/v2/core/external/platform/platform_types.dart:221-277`
- Test: `test/unit/dianping_dine_in_contract_test.dart`（新建）

- [ ] **Step 1: 写失败测试**

```dart
import 'package:eatwhat_app/v2/core/external/platform/platform_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DineInMatchResult 新字段带默认值，旧构造不破坏', () {
    const match = DineInMatchResult(
      platform: 'dianping',
      providerDisplayName: '大众点评',
      merchantId: 'm1',
      merchantName: '锅气食堂',
      matchedDishName: '麻婆豆腐',
      url: 'https://example.com/shop',
    );
    expect(match.dishes, isEmpty);
    expect(match.source, 'provider');
    expect(match.linkTarget, ExecutionLinkTarget.web);
    expect(match.fallbackUrl, isNull);
    expect(match.capabilityReason, isNull);
  });

  test('DineInDish 承载菜名/价格/图/dishId', () {
    const dish = DineInDish(
      name: '麻婆豆腐',
      price: Money(amount: 28),
      imageUrl: 'https://example.com/d.jpg',
      dishId: 'd1',
    );
    expect(dish.name, '麻婆豆腐');
    expect(dish.price?.amount, 28);
    expect(dish.imageUrl, 'https://example.com/d.jpg');
    expect(dish.dishId, 'd1');
  });

  test('DineInExecutionSnapshot 支持 message', () {
    const snapshot = DineInExecutionSnapshot(
      status: ExecutionAvailabilityStatus.partial,
      providerStates: [],
      matches: [],
      message: '搜索入口',
    );
    expect(snapshot.message, '搜索入口');
  });
}
```

- [ ] **Step 2: 跑测试确认失败**

Run: `flutter test test/unit/dianping_dine_in_contract_test.dart`
Expected: FAIL — DineInDish 未定义、dishes/source/linkTarget/fallbackUrl/capabilityReason/message 不存在。

- [ ] **Step 3: 最小实现**

在 `platform_types.dart` DineInMatchResult 之前新增：

```dart
class DineInDish {
  const DineInDish({
    required this.name,
    this.price,
    this.imageUrl,
    this.dishId,
  });

  final String name;
  final Money? price;
  final String? imageUrl;
  final String? dishId;
}
```

DineInMatchResult 构造与字段追加（保留既有全部字段，新字段带默认）：

```dart
    this.note,
    this.dishes = const [],
    this.source = 'provider',
    this.linkTarget = ExecutionLinkTarget.web,
    this.fallbackUrl,
    this.capabilityReason,
  });
```
```dart
  final String? note;
  final List<DineInDish> dishes;
  final String source;
  final ExecutionLinkTarget linkTarget;
  final String? fallbackUrl;
  final String? capabilityReason;
```

DineInExecutionSnapshot 追加：

```dart
    required this.matches,
    this.message,
  });
```
```dart
  final List<DineInMatchResult> matches;
  final String? message;
```

- [ ] **Step 4: 跑测试确认通过**

Run: `flutter test test/unit/dianping_dine_in_contract_test.dart`
Expected: PASS（3 tests）。

- [ ] **Step 5: commit（悬挂待授权）**

```bash
git add lib/v2/core/external/platform/platform_types.dart test/unit/dianping_dine_in_contract_test.dart
git commit -m "feat: 堂食契约预留菜品与跳转来源字段"
```

---

## Task 2: _parseDineInMatch 解析新字段

**Files:**
- Modify: `lib/v2/core/external/platform/execution_proxy_platform_provider.dart:176-208`
- Test: `test/unit/dianping_dine_in_contract_test.dart`

- [ ] **Step 1: 写失败测试**（追加到 Task 1 测试文件）

```dart
  test('_parseDineInMatch 解析 dishes/source/linkTarget/fallbackUrl', () {
    final provider = DianpingProvider();
    final match = provider.debugParseDineInMatch({
      'merchantId': 'shop_1',
      'merchantName': '锅气食堂',
      'matchedDishName': '麻婆豆腐',
      'jumpUrl': 'dianping://shop?id=1',
      'webUrl': 'https://m.dianping.com/shop/1',
      'source': 'dianping_open_api',
      'linkTarget': 'app',
      'capabilityReason': '到店餐饮 API',
      'dishes': [
        {'name': '麻婆豆腐', 'price': 28, 'imageUrl': 'https://x/d.jpg', 'dishId': 'd1'},
      ],
    });
    expect(match.source, 'dianping_open_api');
    expect(match.linkTarget, ExecutionLinkTarget.app);
    expect(match.fallbackUrl, 'https://m.dianping.com/shop/1');
    expect(match.capabilityReason, '到店餐饮 API');
    expect(match.dishes.single.name, '麻婆豆腐');
    expect(match.dishes.single.price?.amount, 28);
    expect(match.dishes.single.dishId, 'd1');
  });
```

> 注：`debugParseDineInMatch` 为测试可见入口。若不愿加测试专用方法（testing-anti-patterns），改为通过 `searchMerchantCandidates` + 录制 client 返回上述 JSON 来断言（参照 execution_proxy_provider_routes_test.dart 的 _RecordingExecutionProxyClient）。**优先用后者**，避免给生产类加测试专用方法。

- [ ] **Step 2: 跑测试确认失败**

Run: `flutter test test/unit/dianping_dine_in_contract_test.dart`
Expected: FAIL — source 默认 'proxy'、dishes 空、linkTarget web。

- [ ] **Step 3: 最小实现**

`_parseDineInMatch` 内，参照 `_parseDeliveryMatch` 的 url/linkTarget/fallback 逻辑：

```dart
    final appUrl = _firstString(json, const ['appUrl', 'app_url']);
    final webUrl = _firstString(json, const ['webUrl', 'web_url', 'fallbackUrl', 'fallback_url']);
    final primaryUrl = _firstString(json, const ['jumpUrl', 'jump_url', 'url']);
    final url = appUrl.isNotEmpty ? appUrl : (primaryUrl.isNotEmpty ? primaryUrl : webUrl);
    final rawTarget = _firstString(json, const ['linkTarget', 'link_target']).toLowerCase();
    final linkTarget = appUrl.isNotEmpty || rawTarget == 'app'
        ? ExecutionLinkTarget.app
        : rawTarget == 'none' ? ExecutionLinkTarget.none : ExecutionLinkTarget.web;
    final dishes = (json['dishes'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map((d) {
          final p = _number(d, const ['price', 'amount']);
          return DineInDish(
            name: _firstString(d, const ['name', 'dishName']),
            price: p == null ? null : Money(amount: p),
            imageUrl: _nullableString(d, const ['imageUrl', 'image_url', 'image']),
            dishId: _nullableString(d, const ['dishId', 'dish_id', 'id']),
          );
        })
        .toList();
```

并在 return 的 DineInMatchResult 中：`url: url`、`fallbackUrl: webUrl.isNotEmpty && webUrl != url ? webUrl : null`、`source: _firstString(json, const ['source']).trim().isEmpty ? 'proxy' : _firstString(json, const ['source'])`、`linkTarget: linkTarget`、`capabilityReason: _nullableString(json, const ['capabilityReason', 'capability_reason'])`、`dishes: dishes`。

- [ ] **Step 4: 跑测试确认通过**

Run: `flutter test test/unit/dianping_dine_in_contract_test.dart test/unit/execution_proxy_provider_routes_test.dart`
Expected: PASS（含既有到店路由测试不回归）。

- [ ] **Step 5: commit（悬挂待授权）**

```bash
git add lib/v2/core/external/platform/execution_proxy_platform_provider.dart test/unit/dianping_dine_in_contract_test.dart
git commit -m "feat: 堂食代理解析菜品列表与跳转来源"
```

---

## Task 3: 点评能力去虚标 + 兜底卡去虚标

**Files:**
- Modify: `lib/v2/core/external/platform/providers/dianping_provider.dart:12-19`
- Modify: `lib/v2/core/services/v2_execution_fallback_link_service.dart:61-97`
- Test: `test/unit/v2_execution_service_test.dart`

- [ ] **Step 1: 写失败测试**（追加到 v2_execution_service_test.dart 堂食兜底测试）

```dart
    expect(result.matches.first.source, 'deep_link_fallback');
    final dianping = result.matches.firstWhere((m) => m.platform == 'dianping');
    expect(dianping.supportsMerchantDetail, isFalse);
    expect(dianping.linkTarget, ExecutionLinkTarget.web);
```

并新增能力测试：

```dart
  test('大众点评 Phase 1 仅支持导航跳转，不虚标检索能力', () {
    final provider = DianpingProvider();
    expect(provider.capabilities.supportsNavigation, isTrue);
    expect(provider.capabilities.supportsMerchantSearch, isFalse);
    expect(provider.capabilities.supportsDishSearch, isFalse);
    expect(provider.capabilities.supportsPrefillCart, isFalse);
    expect(provider.capabilities.supportsMerchantDetail, isFalse);
    expect(provider.capabilities.supportsReservation, isFalse);
  });
```

- [ ] **Step 2: 跑测试确认失败**

Run: `flutter test test/unit/v2_execution_service_test.dart`
Expected: FAIL — 当前 capabilities 全 true；兜底卡 source 默认 'provider'、supportsMerchantDetail true。

- [ ] **Step 3: 最小实现**

dianping_provider.dart 能力矩阵：

```dart
          capabilities: const ProviderCapabilityMatrix(
            supportsNavigation: true,
          ),
```

buildDineInFallbacks 点评卡：`supportsMerchantDetail: true` 删除（默认 false），追加 `source: 'deep_link_fallback'`、`capabilityReason: 'H5 搜索兜底'`、`linkTarget: ExecutionLinkTarget.web`。地图卡追加 `source: 'deep_link_fallback'`、`linkTarget: ExecutionLinkTarget.web`。

- [ ] **Step 4: 跑测试确认通过**

Run: `flutter test test/unit/v2_execution_service_test.dart test/unit/execution_proxy_provider_routes_test.dart`
Expected: PASS（到店路由测试直接调 provider 方法，不受能力矩阵影响，仍绿）。

- [ ] **Step 5: commit（悬挂待授权）**

```bash
git add lib/v2/core/external/platform/providers/dianping_provider.dart lib/v2/core/services/v2_execution_fallback_link_service.dart test/unit/v2_execution_service_test.dart
git commit -m "fix: 大众点评能力诚实化为仅跳转并标注兜底来源"
```

---

## Task 4: matchDineIn 兜底补 message

**Files:**
- Modify: `lib/v2/core/services/v2_execution_service.dart:249-287`
- Test: `test/unit/v2_execution_service_test.dart`

- [ ] **Step 1: 写失败测试**（追加到堂食兜底测试）

```dart
    expect(result.message, contains('搜索入口'));
```

- [ ] **Step 2: 跑测试确认失败**

Run: `flutter test test/unit/v2_execution_service_test.dart`
Expected: FAIL — message 为 null。

- [ ] **Step 3: 最小实现**

matchDineIn 两处返回兜底的 DineInExecutionSnapshot 追加 `message: '未接入实时店铺检索，先打开搜索入口附近同款。'`（与 delivery 兜底口径一致）。

- [ ] **Step 4: 跑测试确认通过**

Run: `flutter test test/unit/v2_execution_service_test.dart`
Expected: PASS。

- [ ] **Step 5: commit（悬挂待授权）**

```bash
git add lib/v2/core/services/v2_execution_service.dart test/unit/v2_execution_service_test.dart
git commit -m "feat: 堂食兜底返回诚实提示文案"
```

---

## Task 5: 结果页堂食分支接线 DineInExecutionPage

**Files:**
- Modify: `lib/v2/features/result/result_page.dart:759-767`
- Test: `test/widget/result_dine_in_navigation_test.dart`（新建）

- [ ] **Step 1: 写失败测试**

参照既有结果页 widget 测试搭建（ResultPage + 推荐 + 选菜），触发堂食执行入口，断言进入 DineInExecutionPage：

```dart
    expect(find.byType(DineInExecutionPage), findsOneWidget);
```

> 搭建细节参照 test/widget/result_execution_shortcuts_test.dart 与既有 ResultPage 测试的 pump 方式（Hive tempDir 初始化、TickerProvider 多帧 pump）。若结果页堂食入口经快捷回调，则直接调用页面执行方法触发 path=dineIn。

- [ ] **Step 2: 跑测试确认失败**

Run: `flutter test test/widget/result_dine_in_navigation_test.dart`
Expected: FAIL — 当前盲跳，findsOneWidget 找不到 DineInExecutionPage。

- [ ] **Step 3: 最小实现**

result_page.dart 堂食分支替换为（照外卖分支同构）：

```dart
      case ExecutionPath.dineIn:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DineInExecutionPage(
              intent: ExecutionIntent(
                recipe: recipe,
                pairings: _pairings
                    .map((p) => PairingSelection(
                          category: p.category,
                          title: p.title,
                          subtitle: p.subtitle,
                        ))
                    .toList(),
                sourceTags: _displayTags,
                preferredPath: ExecutionPath.dineIn,
                recommendationContext: _recommendationContext,
                recommendationPosition: _positionFor(recipe),
              ),
            ),
          ),
        );
        return;
```

确保 import DineInExecutionPage（execution_home_page.dart）。`_platformJumpService.openDianpingDineIn` 保留（卡片级/兜底仍可用），结果页不再盲跳。

- [ ] **Step 4: 跑测试确认通过**

Run: `flutter test test/widget/result_dine_in_navigation_test.dart test/widget/result_execution_shortcuts_test.dart`
Expected: PASS。

- [ ] **Step 5: commit（悬挂待授权）**

```bash
git add lib/v2/features/result/result_page.dart test/widget/result_dine_in_navigation_test.dart
git commit -m "feat: 结果页去堂食进入结构化跳转页而非盲跳"
```

---

## Task 6: 去堂食卡片 source-aware 标签 + dishes 渲染

**Files:**
- Modify: `lib/v2/features/execution/execution_home_page.dart:594-659`
- Test: `test/widget/v2_execution_flow_test.dart`

- [ ] **Step 1: 写失败测试**（追加到既有 DineInExecutionPage 测试）

```dart
    // 兜底卡动作标签诚实化
    expect(find.text('打开点评搜索'), findsOneWidget);
```

并新增 dishes 渲染测试：构造带 dishes 的 DineInMatchResult snapshot，断言菜名出现。

- [ ] **Step 2: 跑测试确认失败**

Run: `flutter test test/widget/v2_execution_flow_test.dart`
Expected: FAIL — 当前标签为「打开大众点评」，无 dishes 渲染。

- [ ] **Step 3: 最小实现**

`_dineInActionLabel` 按 source/linkTarget 分支：

```dart
  String _dineInActionLabel(DineInMatchResult match) {
    if (match.source == 'deep_link_fallback' || match.source == 'deeplink') {
      return match.platform == 'apple_maps' ? '在地图中搜索' : '打开点评搜索';
    }
    final provider = _providerActionName(
      platform: match.platform,
      displayName: match.providerDisplayName,
    );
    return '查看$provider';
  }
```

卡片 metadata 之后、action 之前，当 `match.dishes.isNotEmpty` 渲染菜品 Wrap（菜名 + 价格，图可选）。Phase 1 dishes 恒空 → 不渲染，视觉不变。保持 ExecutionResultCard 既有框架，仅扩展 child 内容。

- [ ] **Step 4: 跑测试确认通过**

Run: `flutter test test/widget/v2_execution_flow_test.dart test/widget/app_v2_router_test.dart`
Expected: PASS。

- [ ] **Step 5: commit（悬挂待授权）**

```bash
git add lib/v2/features/execution/execution_home_page.dart test/widget/v2_execution_flow_test.dart
git commit -m "feat: 去堂食卡片按来源诚实标注并预留菜品展示"
```

---

## Task 7: 全量回归与复审

- [ ] **Step 1: 静态分析**

Run: `flutter analyze`
Expected: 无 error/warning（info 不新增）。用行首锚定 grep 核验 error/warning 计数。

- [ ] **Step 2: 全量测试**

Run: `flutter test`
Expected: 全绿。

- [ ] **Step 3: 格式化**

Run: `dart format lib/v2/core/external/platform/platform_types.dart lib/v2/core/external/platform/execution_proxy_platform_provider.dart lib/v2/core/external/platform/providers/dianping_provider.dart lib/v2/core/services/v2_execution_fallback_link_service.dart lib/v2/core/services/v2_execution_service.dart lib/v2/features/result/result_page.dart lib/v2/features/execution/execution_home_page.dart test/unit/dianping_dine_in_contract_test.dart test/widget/result_dine_in_navigation_test.dart`

- [ ] **Step 4: 代码复审**

按 superpowers:requesting-code-review 派复审 subagent，核对契约加法兼容、能力去虚标无回归、框架未动。

- [ ] **Step 5: 模拟器验收（用户）**

结果页选菜→去堂食→点评搜索卡跳转，确认菜名带入点评搜索。

- [ ] **Step 6: commit 汇总（悬挂待授权）**

用户授权后统一提交各 Task。

---

## 自审

- Spec 覆盖：3.1 接线→Task5；3.2 去虚标→Task3；3.3 契约→Task1/2；3.4 卡片→Task6；message→Task4；测试→各 Task + Task7。无遗漏。
- 占位扫描：无 TBD/TODO；Task5/6 测试搭建参照既有测试（已给出参照文件与 pump 要点）。
- 类型一致：DineInDish(name/price/imageUrl/dishId)、source/linkTarget/fallbackUrl/capabilityReason/message 在 Task1 定义，Task2/3/4/6 一致引用。
- 兼容：既有 matchDineIn 兜底测试、到店路由测试、DineInExecutionPage snapshot 测试均不回归（已核对）。