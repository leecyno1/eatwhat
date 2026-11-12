# 菜品 → 大众点评餐厅反向跳转 设计文档（路径 C · Phase 1）

日期：2026-11-12
状态：设计已获用户批准（Phase 1 = 轻跳转 + 预留契约；Phase 2 真实 API 适配器后置）
关联任务：#219（落地）、#218（归属调研，已完成）、#217（美团资质跟进）、#228（到店餐饮注册，已关闭）

> **决策更新（2026-11-12，#228）**：实测 [到店餐饮业务页](https://developer.meituan.com/isv/daocan) 的 8 项开放能力**全是商家侧**（到店买单 / 团购核销 / 到店广告 / 顾客点餐自助核销 / 联名会员卡 / 评价管理 / 电子菜单[即将上线，商家上传菜品] / 餐饮座位预订[即将上线]），**没有面向消费者 App 的「门店列表 / 菜品搜索 / 按菜品反查餐厅」接口**。因此 §3.5 设想的「到店餐饮 API → 真实商家检索 + 菜品列表」前提不成立。用户裁定 **A：不为反向跳转注册到店餐饮**（省掉合同 + 约 10 万保证金 + WAF/等保/保险），反向跳转就用已实现的 Phase 1 deeplink。Phase 2 真实消费者 dine-in 搜索 API 暂无自助入口，**后置待定**；§3.3/§3.4 的加法契约与展示预留保留不动，将来若有合规消费者数据源仍可零改动接入。

## 1. 背景与目标

用户在结果页选定一道菜后，「去堂食」应能反向跳到大众点评里能吃到这道菜的优质餐厅。

调研结论（#218）：大众点评开放能力（原北极星 open.dianping.com）已被美团技术服务合作中心承接，无独立入口；developer.dianping.com 为「美团餐饮直连平台」。同一企业资质可复用，但「到店餐饮」是另一条业务线，需单独开通 + 合同 + 门店映射授权，appAuthToken 不跨业务，三方服务商保证金口径 10 万。因此点评真实 API 同样要等资质审核，**但跳转现在就能做**。

用户选定路径 C：**先跳转后 API**。Phase 1 立刻上线结构化的菜名→点评跳转；同时把 API 契约预留好，Phase 2 到店餐饮 API 开通后只换适配器数据源，界面零改动。

目标（Phase 1）：
- 结果页「去堂食」从盲跳改为进入结构化「去堂食」页，按菜名展示点评搜索 / 地图附近跳转卡。
- 去掉大众点评能力矩阵的虚标，诚实反映「当前仅跳转」。
- 以加法、带默认值的方式扩展堂食契约类型，为 Phase 2 真实商家 + 菜品数据预留位置。

非目标（Phase 1 不做）：
- 不新建服务端适配器（用户已选轻跳转；适配器留到 Phase 2 真接 API 时才建，避免造一个只返回 deeplink 的冗余服务）。
- 不接真实到店餐饮 API、不拉真实商家/菜品列表。
- 不重做 UI 框架（框架锁定，只接线 + 扩展既有卡片）。

## 2. 现状（核对代码后的事实）

- `lib/v2/features/result/result_page.dart:759-767`：堂食分支直接 `openDianpingDineIn(_executionKeyword)` 盲跳，**绕过**已建好的 `DineInExecutionPage`。外卖分支（734-757）则构建 `ExecutionIntent` 后 `Navigator.push`。
- `lib/v2/features/execution/execution_home_page.dart:537-659`：`DineInExecutionPage` 已完整建好，`initState` 调 `V2ExecutionService.matchDineIn(intent)`，用 `ExecutionResultCard` 渲染商家卡（merchantName / matchedDishName / rating / pricePerPerson / distance），点卡 `launchUrl(match.url)`。
- `lib/app/app_router.dart:153-166`：路由 `AppV2Routes.executionDineIn` → `DineInExecutionPage(intent, snapshot?)`，载体 `AppV2DineInExecutionRouteData`。执行首页 `_openDineIn`（142-159）已用此路由。
- `lib/v2/core/services/v2_execution_service.dart:232-287`：`matchDineIn` 按 `isConfigured && capabilities.supportsMerchantSearch` 过滤 provider；无可用 provider 或 matches 为空时回退 `_fallbackLinkService.buildDineInFallbacks(intent, location)`。
- `lib/v2/core/services/v2_execution_fallback_link_service.dart:61-97`：`buildDineInFallbacks` **已能按菜名**生成「大众点评搜索（m.dianping.com/search?keyword=）+ Apple 地图附近」两张 `DineInMatchResult` 卡。点评卡当前 `supportsMerchantDetail:true`（虚标，搜索 deeplink 并不提供商家详情）。
- `lib/v2/core/external/platform/providers/dianping_provider.dart:12-19`：6 项能力全 true（虚标）。
- `lib/v2/core/external/platform/platform_types.dart`：`DineInMatchResult`（221-251）只有 `matchedDishName` 字符串，无 `dishes[]/source/linkTarget/fallbackUrl/capabilityReason`；`DineInExecutionSnapshot`（267-277）无 `message`。对照 `DeliveryMatchResult`（185-219）已有 `source/linkTarget/fallbackUrl/productId/price/capabilityReason`。
- `lib/v2/core/external/platform/execution_proxy_platform_provider.dart:176-208`：`_parseDineInMatch` 当前不解析上述新字段。
- `lib/v2/core/services/v2_platform_jump_service.dart:28-38`：`openDianpingDineIn` = dianping://searchshoplist → m.dianping.com/search/keyword → Apple 地图，三级兜底。保留作卡片级跳转能力。

关键判断：Phase 1 的「结构化跳转」所需基建（去堂食页 + 按菜名兜底卡）**已存在**，唯一缺口是结果页堂食分支没接上去。因此 Phase 1 改动很轻。

## 3. 设计

### 3.1 结果页堂食分支接线（核心）

把 `result_page.dart` 堂食分支改为与外卖分支同构：构建 `ExecutionIntent`（recipe / pairings / sourceTags / preferredPath: dineIn / recommendationContext / recommendationPosition）→ `Navigator.push(DineInExecutionPage(intent: intent))`。

- 复用既有 `DineInExecutionPage`，不新造页面。
- 保留 `openDianpingDineIn` 作为兜底：若进入页面后无任何可跳转卡（极端情况），页面已有 `ExecutionUnavailableState` 诚实提示；不再在结果页盲跳。
- 埋点：参照执行首页 `_openDineIn`，记录 `recordExecutionPathChosen(dineIn)` 与 `recordExecutionStarted`（若结果页已有对应 telemetry 钩子则复用，不新增重复埋点）。

### 3.2 能力矩阵去虚标

`DianpingProvider` Phase 1 能力改为：`supportsNavigation=true`，其余（dishSearch / merchantSearch / prefillCart / merchantDetail / reservation）= false。

效果：`matchDineIn` 的 `availableProviders` 为空 → 走 `buildDineInFallbacks` 的诚实跳转卡。这是 Phase 1 的**有意路径**，而非异常兜底。Phase 2 接 API 时把 `supportsMerchantSearch`（及视 API 能力的 merchantDetail）翻 true。

`buildDineInFallbacks` 同步去虚标：点评卡 `supportsMerchantDetail:true` → false，并补 `source='deep_link_fallback'`、`capabilityReason='H5 搜索兜底'`、`linkTarget=web`；地图卡补 `source='deep_link_fallback'`、`linkTarget=web`。

### 3.3 契约扩展（加法、带默认值、向后兼容）

`platform_types.dart`：
- 新增 `DineInDish`：`name`（必填）、`price`（Money?）、`imageUrl`（String?）、`dishId`（String?）。
- `DineInMatchResult` 增字段：`dishes`（`List<DineInDish>`，默认 `const []`）、`source`（String，默认 `'provider'`）、`linkTarget`（ExecutionLinkTarget，默认 web）、`fallbackUrl`（String?）、`capabilityReason`（String?）。既有字段与构造签名不变，新字段全可选/带默认。
- `DineInExecutionSnapshot` 增 `message`（String?），与 `DeliveryExecutionSnapshot` 对齐。

`execution_proxy_platform_provider.dart` `_parseDineInMatch`：解析 `dishes[]`（name/price/imageUrl/dishId）、`source`、`linkTarget`、`fallbackUrl`、`capabilityReason`，缺省回退与 delivery 解析一致。Phase 1 无服务端返回这些字段，解析逻辑空跑但为 Phase 2 就绪。

### 3.4 去堂食页卡片（最小扩展，框架不动）

`DineInExecutionPage` 的 `ExecutionResultCard`：
- 动作标签按 `source`/`linkTarget` 诚实化：兜底/deeplink → 「打开点评搜索」/「在地图中搜索」；Phase 2 API → 「查看餐厅」。
- 当 `match.dishes` 非空时渲染菜品（菜名 + 价格 + 图，Phase 1 恒为空 → 不渲染）。这是 Phase 2 的展示预留，Phase 1 不改变现有视觉。
- `fallbackUrl` 存在时，主链接打开失败可回退（复用既有 `_openExternalLink`，必要时加兜底）。

### 3.5 Phase 2 契约（后置，不在本次实现）

> **前提修正（2026-11-12，见顶部决策更新）**：到店餐饮开放 API 经实测为商家侧，**不提供**下文设想的消费者「商家检索 + 菜品列表」。本节仅作为「将来若出现合规消费者 dine-in 数据源」的契约预留保留，**不代表到店餐饮线可用**；用户已裁定不注册到店餐饮（A）。

新建 `scripts/dianping_dine_in_adapter_server.dart`：菜名 + 坐标 → 真实到店餐饮商家检索 + 菜品列表 → `source='dianping_open_api'`、`dishes[]` 填充、`merchantId`、餐厅详情 deeplink。代理注册 + `DIANPING_DINE_IN_ADAPTER_URL/TOKEN` + 翻 `supportsMerchantSearch=true`。因 3.3/3.4 已铺好契约与展示，**界面零改动**。

## 4. 数据流（Phase 1）

结果页选菜 → 堂食分支构建 ExecutionIntent → DineInExecutionPage → matchDineIn → （Dianping supportsMerchantSearch=false）→ buildDineInFallbacks（按菜名）→ 点评搜索卡 + 地图卡 → 用户点卡 → launchUrl 点评搜索该菜名 → 点评 surfaced 优质餐厅。

## 5. 错误处理

- 无可跳转卡：页面 `ExecutionUnavailableState` 诚实提示「附近店铺暂时找不到」，不盲跳、不引导开发者平台。
- 跳转失败：`launchUrl` 返回 false 时 SnackBar 提示；有 `fallbackUrl` 则尝试兜底。
- 定位失败：`matchDineIn` 的 `_locationResolver` 既有兜底坐标不变。

## 6. 测试策略（TDD）

- 契约单测：`DineInMatchResult` 新字段默认值；`_parseDineInMatch` 解析 dishes/source/linkTarget/fallbackUrl/capabilityReason（含缺省）。
- 能力单测：`DianpingProvider` Phase 1 仅 navigation=true；`matchDineIn` 在 supportsMerchantSearch=false 时走 buildDineInFallbacks 且卡 source='deep_link_fallback'、点评卡 supportsMerchantDetail=false。
- Widget 测试：结果页堂食分支 → 进入 DineInExecutionPage（更新既有断言盲跳的测试）；去堂食页渲染兜底卡、动作标签诚实化。
- 回归：`flutter analyze` 无 error/warning；`flutter test` 全量绿。

## 7. 影响面与风险

- 改动文件：result_page.dart、dianping_provider.dart、v2_execution_fallback_link_service.dart、platform_types.dart、execution_proxy_platform_provider.dart、execution_home_page.dart（卡片最小扩展）。
- 既有测试可能需更新：`test/widget/v2_execution_flow_test.dart`、`test/widget/app_v2_router_test.dart`、结果页堂食快捷入口相关测试（断言盲跳的改为断言进页面）。
- 风险：能力矩阵翻 false 会改变 matchDineIn 路径——由「尝试 provider（可能抛错被吞）」变为「直接诚实兜底」，行为更可预期，无回归风险。契约扩展全加法带默认，不破坏既有构造。
- 框架锁定：不重做 UI，只接线 + 扩展既有卡片。

## 8. 参考来源

- [美团技术服务合作中心](https://developer.meituan.com/)
- [美团服务零售业务（大众点评 open.dianping.com）](https://open.dianping.com/)
- [美团餐饮直连平台 developer.dianping.com](https://developer.dianping.com/)
- [美团开放平台入口与保证金口径](https://www.elys.cn/articles/033-meituan-open-platforms-guide/index.html)
- [美团技术团队：菜品是到店餐饮业务基石](https://tech.meituan.com/)