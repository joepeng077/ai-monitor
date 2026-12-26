# AI Monitor 1.6.0 公开版审计

审计日期为 2026-12-26，比较基线为公开版 1.5.0 的 `d57179f`。下表**全部行号均按基线**，便于重构后复查。可用 `git show d57179f:Sources/AIMonitorCore/MachineVitals.swift | cat -n` 对照。表中 `Core/` 代表 `Sources/AIMonitorCore/`，测试名对应 `Tests/AIMonitorCoreTests/` 下的同名文件。

范围包括 App、核心源码、WidgetKit 扩展、测试、全部 docs、README、CHANGELOG、贡献和来源说明、SwiftPM 清单、XcodeGen 配置、已提交的 Xcode 工程与两个 Info.plist。仅核查这个公开工作树。未发现已实现的账户读取、凭据访问、网络适配器、遥测或常驻后台服务。此结论限于本次源码和构建配置检查。

## 1. 模块和数据流

### 基线

- **构建边界**。`Package.swift:4–13` 只有核心库和测试 target，无第三方依赖。`project.yml:10–50` 与 `AIMonitor.xcodeproj/project.pbxproj:191–228,259–312` 将同一目录下的 Swift 核心文件分别编入宿主和扩展。两者没有通过 SwiftPM 动态共享状态。宿主嵌入扩展，App 的 `LSUIElement` 为真。
- **菜单**。`App/PulseMonitorApp.swift:4–23` 以 `MenuBarExtra` 创建窗口，保存一次系统采样，构造 Codex、Claude、WorkBuddy 三个 `notConfigured` 快照。`MonitorMenu` 查找行，`ProviderStatusRow` 自行拼接套餐、主文案和说明。`SystemSummaryStrip` 显示核数、内存和磁盘百分比。
- **两套展示模型**。`MonitorSnapshot` 是可编码的单来源文本结构，含来源、可用状态、可选套餐、主副文案、时间。`PublicWidgetSnapshot` 是内存中的组件布局输入，包含独立窗口、每日数据、费用、积分和服务专用字段。两者没有自动转换器、共享持久化缓存或导入入口。Codex 和 Claude 复用同一组字段，单次各传一份快照。
- **校验**。`WidgetDisplayValidation` 校验部分文本和非负数，`WidgetQuota` 另校验百分比，`MonitorSnapshot` 独立校验套餐，`LocalOnlyPolicy.accepts` 只比较文字长度。`WidgetUsageDay.completeDays` 按调用方日历补齐完整自然日，取日内最新时间戳。含今日路径分散在 Gemini 和豆包卡片。
- **注册**。`Widgets/MonitorWidgets.swift:4–13,15–211` 的单一时间线每五分钟请求更新。12 个账户 kind 固定传 `.empty`。Mac 在创建视图时读取机器状态，使用时间线日期标记刷新时间。13 个 kind 包括 4 个 Claude、3 个 Codex、Mac、DeepSeek、WorkBuddy、Gemini、Grok 和豆包。Codex 总览、WorkBuddy、豆包各支持两种尺寸，合计 16 个组合。

### 1.6.0 的职责划分

| 路径 | 数据流和不变量 |
| --- | --- |
| 本机 | `MachineVitals.read()` 仅访问 ProcessInfo 和根卷容量属性 → `VitalsSample` 绑定采样时间 → `DataFreshness` 校验年龄 → `VitalsDisplay` 生成六项可视与朗读文本。菜单和扩展各自采样 |
| 菜单 | `MenuModel` 在打开或手动请求时异步采样，检查取消状态后才回写。`MonitorPanel` 只渲染状态，`RefreshPhase` 限定空闲、读取、已刷新三种阶段。手动只请求刷新公开版 Mac kind |
| 文本快照 | 直接初始化和解码走同一校验。`recover(_:for:)` 处理缺失、解码失败及来源不符。结构无效时清除原文、套餐和时间并拒绝重新编码。`MonitorPresentation` 负责状态、时效、可见和朗读文本 |
| 账户卡片 | `PublicWidgetMoment.snapshot` 始终从 `.empty` 创建 `WidgetPresentation`。展示模型先处理时间戳，再计算每个 `QuotaPresentation`。UI 只拿到已处理的比例、阈值、重置提示和图表点。虚构样本只在测试和独立预览脚本出现 |
| 日期与图表 | 先排除晚于采样时刻的点，再按渲染时刻和本地日界补齐。`UsageStatistics` 统一合计、日均和安全比例，`DisplayFormat` 统一中文单位、货币、极值、缺值与语音 |
| WidgetKit | `MacTimeline` 预排 0、300、900 秒三个状态，原始采样时间不变。`PublicWidgetTimeline` 仅请求下个自然日更新日期轴。组件注册顺序、kind 和全部尺寸与基线逐一核对一致 |

## 2. 问题清单

高表示公开 API 接收合法 Swift 类型后可能直接崩溃。中表示可能误报、展示已失效信息，或明显影响运行与使用。低表示维护、文案、验证或体验缺口。账户类问题属于对展示模型输入的审计，生产入口一直关闭，没有据此推断用户发生过实际账户错误。

### 高

| ID | 基线文件与行 | 触发条件和影响 | 本轮修复 | 对应验证 |
| --- | --- | --- | --- | --- |
| H1 | `Core/MachineVitals.swift:33–35,38–39` | `UInt64.max` 直接转 `Int64` 会触发运行时错误。极端负可用容量与很小总量可在钳制前使浮点转整数越界 | 是。构造时检查容量关系和精确转换，有效比例使用全宽整数运算 | `MachineVitalsTests` 的超范围内存、非法磁盘和最大整数用例 |

### 中

| ID | 基线文件与行 | 触发条件和影响 | 本轮修复 | 对应验证 |
| --- | --- | --- | --- | --- |
| M1 | `Core/MachineVitals.swift:21–35`，`App/SystemSummaryStrip.swift:8–10`，`Widgets/MacVitalsCard.swift:10–15` | 根卷读取失败与零混淆，缺少可用容量时甚至可报满盘。浮点截断可少报 1 个百分点。菜单与组件存储指标含义不同 | 是。未知用可选值表示，完整区分空、满、近空、近满。两端同列可用、已用比例和总量 | `MachineVitalsTests` |
| M2 | `App/PulseMonitorApp.swift:6,17–20`，`Widgets/MonitorWidgets.swift:4–12,184–186` | 菜单长期复用启动读数；组件创建视图时重读却用条目日期，采样与时间可能错位 | 是。打开菜单重采，采样与时间绑定，5 分钟提示，15 分钟后降级。系统仍有权延后显示条目 | `FreshnessTests`、离屏三阶段图 |
| M3 | `Core/MonitorSnapshot.swift:96–105` | `accountPlan: null` 使旧付费标签复活，当前值合法时错误类型的旧字段也能破坏解码 | 是。仅当前键完全缺失才查旧键，错误可选字段单独丢弃 | `MonitorSnapshotTests`、`SnapshotValidationTests` |
| M4 | `Core/MonitorSnapshot.swift:37–50,103–105,118–128`，`Core/LocalOnlyPolicy.swift:8–10` | 直接构造与解码绕过主副文本校验。控制符、超长组合字符、异常时间或错误来源可进入展示 | 是。统一字段校验、来源匹配和拒绝状态。文本校验不承担敏感内容检测 | `SnapshotValidationTests` 的必填字段、Unicode、损坏 JSON、来源和重编码用例 |
| M5 | `App/ProviderStatusRow.swift:25–38`，`Core/PublicWidgetSnapshot.swift:50–66`，`Widgets/WidgetAppearance.swift:76–90` | 套餐优先于可用状态，缺失、过期或未来时间下仍可能展示或朗读旧数值 | 是。先判断可用状态和样本年龄，再给出可见及朗读内容。禁用态单独处理 | `SnapshotValidationTests`、`WidgetPresentationTests` |
| M6 | `Widgets/QuotaDisplay.swift:35–58`，`Widgets/ClaudeCards.swift:22–45,84–94`，`Widgets/CodexCards.swift:191–208`，`Widgets/WorkBuddyCard.swift:19–42` | 部分行、Fable、紧凑条与积分跨周期后继续显示旧数值。不同卡片的到期判定不一致 | 是。统一 `reset ≤ now` 隐藏关联值和填充，保留独立有效窗口、已完成历史与待更新提示 | `QuotaPresentationTests`、`WidgetPresentationTests` |
| M7 | `Widgets/CodexCards.swift:155–161`，`Widgets/ClaudeCards.swift:200–215`，`Widgets/GrokCard.swift:13–18`，`Widgets/DoubaoCard.swift:28–33`，`Widgets/WidgetAppearance.swift:95–103` | 20% 同时存在红色与金色规则。19.99% 显示 20%，微小余量显示零，跨年重置时间含糊 | 是。统一以原值比较 20、40 两界，整数向下取，正小量显示 `<1%`。时刻和倒计时共用注入时钟 | `QuotaPresentationTests`、`DisplayFormatTests` |
| M8 | `Core/WidgetUsageDay.swift:21–32`，`Widgets/GeminiCard.swift:7–16`，`Widgets/DoubaoCard.swift:35–44` | 从 01:00 开始的一天直接减日可把前日键移到 01:00，漏掉午夜键。相同时间冲突依赖输入顺序。含今日路径重复 | 是。逐日取上个实际日界，冲突标未知，过滤非法和未来观测。完整日与含今日共用实现 | `UsageSeriesTests`、`PublicWidgetSnapshotTests` |
| M9 | `Core/PublicWidgetSnapshot.swift:66` | 豆包最新比例大于 100 时直接丢整条记录，较早读数会重新被当作最新值 | 是。保留时间，值置空。原有测试改为断言保留未知点，新增日内回归 | `PublicWidgetSnapshotTests`、`WidgetPresentationTests` |
| M10 | `Widgets/UsageChart.swift:33–36,71–79`，`Widgets/WorkBuddyCard.swift:71–73,87–109,123–130` | 有限极大值先乘尺寸再除可产生无穷大，直接求和溢出，环图和三项图例不匹配 | 是。先归一化后缩放，增量均值、可失败合计，超过三项时合并尾部并共用同一图例与分段输入 | `UsageSeriesTests`、`DisplayFormatTests` |
| M11 | `Core/DeepSeekDisplayData.swift:18–22`，`Widgets/DeepSeekCard.swift:6,14–24` | 非法币种被重标为人民币，空态默认标元；过月仍会把上月金额称为本月 | 是。显式无效币种隐藏金额，空态中性标注，按本地月份屏蔽旧月费用。保留原构造器省略币种时的 CNY 约定 | `DisplayFormatTests`、`WidgetPresentationTests` 的同一时刻两时区测试 |
| M12 | `Core/CreditDisplayData.swift:19–24`，`Widgets/WorkBuddyCard.swift:19–42` | 大于总量的积分仍以数字出现，周期日期未验证。余额与剩余比例缺失容易混淆 | 是。按上限分别校验，明确未知比例，周期失效清空当期金额 | `WidgetPresentationTests`、离屏检查 |

### 低与后续事项

| ID | 基线文件与行 | 观察 | 本轮修复 | 对应验证或建议 |
| --- | --- | --- | --- | --- |
| L1 | `App/MonitorMenuFooter.swift:9–15`，`App/PulseMonitorApp.swift:17–20`，`Widgets/MonitorWidgets.swift:9–11` | 刷新无反馈、全量请求时间线，静态账户组件也反复调度 | 是。读取中和两秒反馈，限制公开 Mac kind。账户按日更新轴 | 菜单离屏三态、构建、源码核查。实际按键和系统调度待桌面验收 |
| L2 | `Core/MonitorSnapshot.swift:77–83`，`App/MonitorMenu.swift:12–19,31–33` | 副标题暗示已有本地导入入口。三个未启用来源重复生成又再次查找 | 是。明确自动读取已关闭，来源、图标单表驱动 | `SnapshotValidationTests`、菜单图 |
| L3 | `Widgets/QuotaDisplay.swift:30–31,58`，`Widgets/GrokCard.swift:58–67`，`Widgets/UsageChart.swift:29–46,57–63`，`Widgets/WidgetAppearance.swift:43–48` | 分段条与父级重复朗读，部分读屏漏掉重置。图表缺失符号重复，空图仍有网格线穿字，次级文字偏暗 | 是。每个窗口合并为一条语义，隐藏装饰，缺失读作未知，空图简化并提高文字亮度 | `QuotaPresentationTests`、`DisplayFormatTests`、离屏图片。未做真人读屏验收 |
| L4 | `Widgets/ClaudeCards.swift:97–217`，`Widgets/CodexCards.swift:62–189`，`Widgets/DoubaoCard.swift:48–67`，`Widgets/GrokCard.swift:44–57` | 重复方格、数字拆分、阈值与自制重置格式。未来修改容易分叉 | 是。共享 `DualWindowSquare`、`CompactQuotaBlock`、`UsageOverviewCard` 和核心格式化 | 双窗口、单窗口、极小比例和空态离屏图 |
| L5 | `docs/WIDGETS.md:7–19,28`，`README.md:47–50,67–81`，`project.yml:21–22,42–43`，两个 `Info.plist:19–22` | 主尺寸表漏掉两个中号，旧说明混淆两种模型，版本四处重复，缺少英文指南及可复现启动检查 | 是。列全 16 组合，双语指南、版本变量和校验脚本 | 与基线比对注册表及两 target 编译文件清单，核对包内 plist |
| L6 | `Tests/AIMonitorCoreTests/MonitorSnapshotTests.swift:4–101`，`Tests/AIMonitorCoreTests/PublicWidgetSnapshotTests.swift:4–144` | 仅 17 项，缺少本机指标、时间异常、损坏输入、阈值与读屏回归 | 是。新增 7 个测试文件，原有豆包断言同步新语义 | 81 项 XCTest，覆盖率口径见下文 |
| L7 | `App/MonitorMenuHeader.swift:11–18`，`Widgets/WidgetAppearance.swift:5–15,88–118`，`AIMonitor.xcodeproj/project.pbxproj:240–245` | 中文界面字符串分散，工程开发语言为英文，缺少完整双语资源。小号视图有固定字号 | 部分。统一数值和时间、补英文文档。未完成 UI 英文化、系统高对比度和大字号实机验收 | 后续将应用、扩展及核心文案纳入字符串目录，在中英文和高对比度下复核 |

## 3. 兼容与验证边界

- 未新增包依赖、账户 provider、权限、持久化、网络或后台进程。`LocalOnlyPolicy.permitsAccountAutomation` 仍为 `false`。移除原有的菜单全组件刷新调用。未改产品和扩展 bundle identifier。
- 保留合法旧 JSON 和构造调用。无效读数不再以零占位，`MachineVitals` 原始数值及 `diskPercentUsed`、`MonitorSnapshot.refreshedAt`、`DeepSeekDisplayData.currencyCode` 现在可选。外部 Swift 调用方需要解包。豆包越界记录保留日期，值为 nil。
- Xcode 27.3、Swift 6.4.4、arm64。基线 17 项，新版 81 项通过。LLVM 只计 `Sources/AIMonitorCore`，行覆盖率 705/716（98.46%），函数覆盖率 154/156（98.72%）。未执行的函数是已弃用的构造器及 `planLabel` 访问器，旧字段 JSON 解码另有测试。数字不包括 SwiftUI、时间线实际调度和脚本。
- 此次运行环境不能在外层限制内再次启动 `sandbox-exec`。SwiftPM 使用工作树下的缓存和 `swift test --disable-sandbox`，覆盖率另加 `--enable-code-coverage`。仓库脚本默认仍使用普通 `swift test`。Debug、Release 均以 `CODE_SIGNING_ALLOWED=NO` 构建成功。未新增 Swift 编译警告。Xcode 有多目标选择、CoreDevice／CoreSimulator、文件事件与缓存、plist 类型检测和 Metal 工具链环境诊断，基线还出现未链接 AppIntents 时跳过元数据提取的提示。
- `scripts/render-previews.sh --1x` 使用虚构样本检查三种参考尺寸及菜单明暗两种外观。未安装或更换任何桌面小组件。预览不覆盖真实菜单交互、签名、辅助功能朗读或组件图库。
- **启动检查未完全通过**。当前受限会话的 `open -n` 返回 `-10827`。包内 arm64 可执行文件存在且可执行，直接运行包内路径收到 SIGABRT。仅含 SwiftUI 菜单的对照程序在相同打包条件下也于 HIServices 的应用注册阶段中止。逐字节相同的 Debug 主程序与动态库在独立构建目录中通过 8 秒主队列响应检查并自行退出。该检查不能替代原包验证。发布前应在正常登录的图形会话运行 `./scripts/smoke-test.sh`，再完成签名桌面验收。
