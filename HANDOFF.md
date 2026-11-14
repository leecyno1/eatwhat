# 《吃什么》项目交接文档（Handoff）

> 交接时间：2026-11-14。给下一个接手本项目的 Agent：先看这份文档再动手，能避免重复踩坑。

## 一、当前状态总览

| 模块 | 状态 | 说明 |
| --- | --- | --- |
| iOS App Store | **已上架** | 1.0 版已在售（https://apps.apple.com/app/id6829432497） |
| iOS 1.1 | **已上传，待提审** | 1.1.0(5) 已上传 App Store Connect（UPLOAD SUCCEEDED），Apple 后台处理构建版本中，处理完成后需提交审核 |
| 运营后台 | **已上线生产** | https://eatwhat.monkeykingfury.com/admin（admin / 与测试账号同密码） |
| 模拟器 | **可正常测试** | 首页/主题/弹簧物理/多人输入均可用；旧包带 result_demo 会卡启动页，勿用该参数 |
| 美团外卖 | **外部审核阻塞** | 资质认证第 1/4 步（申请单 10475），接口 failCode 11005，已发催审邮件 |

## 二、待办清单（按优先级）

1. **iOS 1.1 提审跟进**：Apple 处理构建版本完成后，在 App Store Connect 把 1.1 提交审核并跟进发布。用 `scripts/support/` 无专用脚本，走 ASC 网页或 ASC API（见下「凭据与密钥引用」）。
2. **Android 上架**：Google Play 注册（$25，用户侧）+ 最新 AAB 构建（`scripts/build_release_client.sh aab`）；国内渠道需 App 备案 + 软著。
3. **合规材料**：工信部 App 备案、软著申请（清单见 `build/release-prep/onboarding-checklist.md`，隐私政策/用户协议草稿在同目录）。
4. **美团审核跟进**：每天 10:00/16:00 cron 监控（见下「监控机制」）。获批后按 `build/meituan-review-status/api-application-draft.md` 提交四接口上线申请 → 真实端到端下单验证。
5. **运营后台迭代**：可加公告运营、菜品库管理、更多数据维度（代码见下「关键文件」）。

## 三、关键文件与配置

### 运营后台（本轮新增）
- `scripts/admin_server.dart`：admin 服务（管理员登录/JWT 鉴权、stats/users/orders API、单页 serve）。
- `scripts/admin_page.dart`：单页管理前端（内联 HTML/JS，无框架依赖）。
- `scripts/support/admin_data.dart`：数据聚合层（读 users.json/payment_orders.json，统计+列表）。
- `test/admin/admin_data_test.dart`：数据层单元测试（+4，不泄露 passwordHash）。
- `scripts/deploy/`：`nginx-admin.conf`（/admin 路由）、`eatwhat-admin.service`（systemd）、`admin.env.example`（环境变量模板）。

### 生产部署架构
- 服务器：`154.194.253.179`（SSH 4414，root，密码在 `~/.qoder/secrets/eatwhat_server_root_password`，600，勿打印）。
- 代码目录：`/opt/eatwhat-backend`（含 admin/auth/proxy/adapter 各 dart 服务 + support/）。
- systemd：`eatwhat-admin`（8792）、`eatwhat-auth`（8789）、`eatwhat-proxy`（8787）、`eatwhat-adapter`（8788）。
- nginx：`/etc/nginx/sites-enabled/eatwhat.monkeykingfury.com`（含 /admin、/eatwhat/、/portal 等路由）。
- 数据文件：`/opt/eatwhat-backend/data/users.json`（用户/会员）、订单文件路径同目录（可能不存在则空）。

### 监控机制
- cron `5f8b7f4e-498b-445a-9331-7d21faa2a84e`「美团开放平台审核监控」：每天 10:00/16:00（Asia/Shanghai），真实 Chrome 读审核页 + 生产探针 + apple 收件箱美团邮件检查（rev 5）。
- 快照：`build/meituan-review-status/latest.json`、`delivery-probe-latest.json`（原子写）。
- iOS 1.1 提审监控：后台 Monitor 每 90 秒查 ASC builds 列表，出现 1.1 即提审（如已超时可重设）。

## 四、凭据与密钥引用（勿打印到对话/日志）

- **App Store Connect API（吃什么团队）**：`~/.appstoreconnect/private_keys/AuthKey_225ZN37C2H.p8`，key-id=`225ZN37C2H`，issuer-id=`e79e0f6f-5e22-4a9f-a6d4-0db64049825b`，角色 App 管理。总控 `config/registry.yaml` 与 `private/` 已登记可复用（`ASC_ISSUER_ID / ASC_KEY_ID / ASC_KEY_FILE` 映射）。**勿用 newma 的 key（P9BBSZ4CAK，属不同团队）**。
- **iOS 签名**：专用钥匙串 `~/Library/Keychains/eatwhat-signing.keychain-db`，口令在 login 钥匙串 `security find-generic-password -s eatwhat-signing-keychain -w`。解锁：`security unlock-keychain -p "$PW" <kc>` + `set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$PW" <kc>`。描述文件 `EatWhat App Store 2026-11`（team LS66SWVCG2）。
- **共用测试账号**：`17600806220` / `Iv19whot@123`（auth_service.dart 的 seedUsername/seedPassword，管理员与测试用户共用，运营后台同密码）。注意该密码在客户端可见，建议运营后台后续换独立强密码。
- **邮箱**：`apple@monkeykingfury.com`（腾讯企业邮箱，himalaya 已配 maildir+SMTP，客户端密码在 `~/.qoder/secrets/exmail_client_password`）。美团支持邮箱 mtdeveloper@meituan.com。
- **其他**：服务器 root 密码（见上）、美团 AppSecret（`~/.qoder/secrets/meituan_app_secret`）、MiniMax key（服务端 .env，不打包客户端）。

## 五、给下一个 Agent 的操作指引

### 提审 iOS 1.1
1. 查构建版本是否处理完成：`python3` 用 eatwhat 团队 key 查 `https://api.appstoreconnect.apple.com/v1/apps/6829432497/builds`（出现 version=5 即处理完成）。
2. 提审：在 ASC 的「吃什么」应用的 iOS App 里选择 1.1 构建版本，填更新说明后提交审核（或用 ASC API 创建 appStoreVersionSubmission）。
3. 跟进审核状态，通过后发布。

### 部署运营后台更新
1. 改代码后同步：`scp` admin 与 support 文件到 `/opt/eatwhat-backend/`（连接方式见「生产部署架构」）。
2. `systemctl restart eatwhat-admin` 生效；nginx 路由已在 `/admin`，无需改。
3. 验证 `https://eatwhat.monkeykingfury.com/admin` 与 `/admin/api/stats`（带 admin token）。

### 构建与测试
- iOS 最新包：`bash scripts/build_release_client.sh ios`（no-codesign）→ 解锁签名钥匙串 → `xcodebuild archive` → 手工 `Payload/Runner.app` zip 成 IPA（勿用 exportArchive，会 Copy failed）。
- 上传：`xcrun altool --upload-app -f <ipa> -t ios --apiKey 225ZN37C2H --apiIssuer e79e0f6f-...`。
- 模拟器：用 `flutter build ios --debug --simulator --dart-define=DEBUG_MODE=true`（**勿加 V2_DEBUG_BOOTSTRAP=result_demo，会卡启动页**），`xcrun simctl install` 后 launch。

### 美团跟进
- 监控 cron 自动跑，无需手动。获批后按 `build/meituan-review-status/api-application-draft.md` 提交四接口上线申请，再真实 E2E（菜品匹配→预览→提交→收银台）。
- 催审邮件已发（mtdeveloper@meituan.com），回复进 apple 收件箱（cron 会检查）。

## 六、注意事项（避坑）

- 上传 iOS 用 **225ZN37C2H + e79e0f6f**，不要用 newma 的 key（P9BBSZ4CAK，属不同团队，会报 Cannot determine Apple ID）。
- 签名失败 errSecInternalComponent：先解锁 `eatwhat-signing.keychain-db` + set-key-partition-list。
- 模拟器启动卡金色碗页：是 `V2_DEBUG_BOOTSTRAP=result_demo` 导致，去掉该参数重新构建。
- 运营后台管理员密码与测试账号一致（客户端可见），建议后续换独立强密码。
- 上传后 Apple 处理构建版本可能需 30 分钟~数小时，用 Monitor 盯 builds 出现再提审，不必干等。
- 上传 iOS 时遇到 DSA「交易商状态」提示需先完成合规（商务→完成合规要求→我是交易商→填地址/电话/邮箱）。

🤖 Generated with [Qoder](https://qoder.com)
