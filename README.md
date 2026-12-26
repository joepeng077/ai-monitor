# AI Monitor

[English](README.en.md) · [组件清单](docs/WIDGETS.md) · [安全边界](docs/SECURITY.md) · [更新日志](CHANGELOG.md)

**公开版 1.6.0（构建 10）** 是一个本机优先的 macOS 菜单栏应用，包含 13 种 WidgetKit 小组件。打开菜单即可查看这台 Mac 的状态。Mac 状态组件独立采样，其余 12 种账户组件显示「未启用」。界面语言为简体中文。

## 第一次使用

1. 在 macOS 14 或更高版本上用 Xcode 27 构建。仓库附带 Xcode 工程，无需先安装 XcodeGen，也无需配置任何账户。
2. 在有图形会话的终端中运行以下命令。验证脚本先运行 Swift 测试，再构建未配置开发者签名的 Debug 应用，并核对宿主和内嵌扩展的版本号。

```sh
./scripts/verify.sh
open -n "$PWD/build/DerivedData/Build/Products/Debug/AI Monitor.app"
```

3. 在屏幕顶部菜单栏找到心电图图标。应用没有常驻 Dock 图标或主窗口。展开面板会采样一次。按 **⌘R** 重新读取本机状态，按 **⌘Q** 退出当前实例。手动刷新只请求更新公开版 Mac 组件，实际调度由系统决定。
4. 如需在桌面使用组件，请在 Xcode 中为宿主和扩展选择自己的签名团队，运行应用，再从系统的「编辑小组件」中添加。命令行编译通过不保证组件已注册。已有同名应用时，请按构建路径区分实例，避免按名称批量退出。

## 如何看读数

| 显示项 | 含义 |
| --- | --- |
| CPU 逻辑核、物理内存 | 系统报告的逻辑处理器数和物理内存总量。两者均为硬件规格 |
| 系统盘可用 | 根卷可用字节数。下方同时列出已用比例与总容量，口径可能与包含可清理空间的系统界面不同 |
| 唤醒时长 | 开机后累计的系统唤醒时间，不含睡眠 |
| 热状态、低电量模式 | 系统给出的热状态等级和低电量模式开关，不表示摄氏温度或剩余电量 |
| 已更新、待刷新、已过期 | 采样后不足 5 分钟、5 至不足 15 分钟、至少 15 分钟。过期或时间回拨时隐藏旧读数 |
| `—`、`0` | 分别表示未知和实际测得的零。新鲜度指采样时间，部分指标仍可能缺失 |

菜单展开期间会重新评估读数年龄。Mac 组件使用自己的时间线，可能与菜单短暂不同步。卡片上的时间为本地采样时间。过期后可打开菜单手动刷新。

### 1.6.0 的展示模型

只有测试和离屏示例提供虚构账户数据。额度按原始剩余百分比分为正常（≥ 40%）、偏低（≥ 20% 且 < 40%）和紧张（< 20%）。低于 1% 的正值显示 `<1%`。到达各自重置时刻后，旧百分比与进度条填充一起隐藏。跨时区、缺失日期、跨月费用及无效快照的处理见[组件说明](docs/WIDGETS.md)。

## 开发与验证

Swift 6，macOS 14+，本次验证使用 Xcode 27.3。Swift 包只包含 `AIMonitorCore` 和 XCTest。应用与扩展直接编译相同的核心源码。可分别执行以下命令。

```sh
swift test
xcodebuild -project AIMonitor.xcodeproj -scheme AIMonitor -configuration Debug \
  -derivedDataPath build/DerivedData build CODE_SIGNING_ALLOWED=NO
```

| 命令 | 输出和适用场景 |
| --- | --- |
| `./scripts/verify.sh --enable-code-coverage` | 运行测试、用 LLVM 汇总核心源码覆盖率、构建并核对包版本 |
| `./scripts/render-previews.sh --1x` | 用虚构样本生成 `build/cards-empty.png`、`build/cards-synthetic.png` 和 `build/menu-synthetic.png`。省略 `--1x` 得到 2 倍图 |
| `./scripts/smoke-test.sh` | 在已登录的图形会话中对刚构建的 Debug 包执行 `open -n -W`。新实例用专用参数报告自己的 PID，主队列 8 秒后再次响应并自行退出。脚本核对两次 PID，无需按名称查找进程 |

受限环境若无法启动 LaunchServices，需在正常图形会话复核启动。离屏图片不覆盖系统组件调度、桌面着色和 VoiceOver 实机朗读。

修改 `project.yml` 后请同步已提交的 `AIMonitor.xcodeproj`。版本和构建号在工程级 `MARKETING_VERSION`、`CURRENT_PROJECT_VERSION` 定义，两个 Info.plist 都通过变量引用。若使用 XcodeGen，可运行 `xcodegen generate` 后核对差异。

**核心库迁移**  1.6.0 将 `MachineVitals` 的数值读数和 `diskPercentUsed`、`MonitorSnapshot.refreshedAt`、`DeepSeekDisplayData.currencyCode` 改为可选值。调用方应显式处理未知。合法旧快照仍可解码，只有缺少 `accountPlan` 键时才读取旧版 `planLabel`。详细变更见[审计报告](docs/AUDIT-1.6.0.md)。

## 隐私与贡献

公开版独立实现，只使用公开系统指标和系统符号。没有登录、数据导入入口、账户自动读取、网络请求、遥测、分析 SDK 或常驻后台服务。不会读取 API Key、Cookie、令牌、钥匙串、浏览器资料或其他应用的私有文件。`LocalOnlyPolicy.permitsAccountAutomation` 固定为 `false`。

[贡献指南](CONTRIBUTING.md) · [来源与商标](NOTICE.md) · [MIT 许可](LICENSE)
