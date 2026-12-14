# AI Monitor

AI Monitor 是一个本机优先的 macOS 菜单栏工具和 WidgetKit 小组件集合。

> 公开版 `1.4.0` 提供十二种小组件。Mac 组件显示本机系统指标，账户组件显示「未启用」。

## 1.4.0 更新

- 新增**豆包工作 额度总览**，提供中号长条和小号方格两种尺寸。长条左侧显示每月额度剩余与重置时间，右侧显示近 5 天的月额度已用比例；小号突出剩余百分比、分段条和重置时间。
- 组件使用 macOS 系统图标。公开版账户读取继续关闭，组件显示「未启用」。

## 1.3.0 更新

- **Codex 剩余额度**新增小号方格。两项额度上下排列，仅有一项时用大数字突出该项剩余额度。
- **Gemini 额度总览**新增中号双栏。左侧显示 5 小时与每周额度，右侧显示含今日的五日 Token 用量，额度条与柱图统一使用 Gemini 蓝。
- **Grok Bot 周额度**新增小号方格，突出剩余百分比、分段电池和重置时间。展示模型可区分共享周额度与独立周额度。

这三款组件使用 macOS 系统图标。公开版账户读取继续关闭。

## 1.2.0 更新

- 独立实现目前保留的八种组件界面：Mac 状态、DeepSeek 余额与五日消耗、WorkBuddy 用量、Claude 用量／双额度／总览、Codex 总览／双限额与五日用量。
- 不包含已移除的 Claude 额度焦点、Codex 周额度和 Codex 横向周额度。
- 增加仅供展示的可选额度、重置次数、Fable、费用和用量模型；未知值与真实 0 分开显示。
- 账户读取继续关闭；没有新增账号连接、数据导入入口、后台采集或网络请求。界面预览不代表账户功能已接入。
- 保留已有公开组件标识，使用系统符号，不分发本机私有实现或品牌图片。

组件范围及兼容说明见 [docs/WIDGETS.md](docs/WIDGETS.md)。

## 1.1.3 更新

- 套餐标签继续使用安全快照提供的原文，保留 `Pro 5x`、`Pro 10x`、`Pro 50x`、`Plus` 的大小写与空格。
- 公开版不根据账户代码推断套餐，也不包含本机专属套餐覆盖。

## 1.1.2 更新

- 固化套餐显示的单一来源：公开版只展示安全 provider 或本地脱敏导入提供的 `accountPlan`。
- 当前 `accountPlan` 优先于旧版 `planLabel`；当前值无效时隐藏标签，不回退为旧付费套餐。
- 不保留本机套餐覆盖，账户自动读取继续保持关闭。

## 1.1.1 更新

- Codex 套餐显示改为由脱敏快照动态提供，不再允许界面回退到固定的付费套餐。
- 菜单与桌面组件共用可选的 `MonitorSnapshot.accountPlan`；安全 provider 传入 `Free` 时，两处都会显示 `Free`。
- 旧版 `planLabel` 快照仍可读取；没有套餐值时隐藏标签，未配置状态保持不变。
- 账户自动读取仍然关闭，本次没有加入 Cookie、令牌、私有日志或非公开接口访问。

## 1.1.0 更新

- 菜单栏弹窗改为 304pt 紧凑原生概览：顶部显示 Mac 摘要，下面依次排列 Codex、Claude、WorkBuddy 状态。
- 删除宽面板、重复说明和卡片嵌套，刷新与退出收进底部命令区。
- 三个账户服务继续显示中性“未启用”状态；本次更新没有加入 Cookie、钥匙串、私有日志或非公开账户接口读取。
- 四张桌面小组件及其隐私边界保持不变。

## 安全边界

- 不提交、读取或上传 API Key、Cookie、令牌、钥匙串、浏览器资料或其他应用私有文件。
- 不含遥测、分析 SDK 或后台服务。
- 账户自动刷新尚未开放。各服务需要先有公开、允许使用的数据方式与单独的隐私审查。
- 所有图标均使用 macOS 系统符号。各服务名称的使用见 [NOTICE.md](NOTICE.md)。

## 本地构建

要求：macOS 14+、Xcode 26+。仓库已包含 Xcode 工程；只有在修改 `project.yml` 后才需要 [XcodeGen](https://github.com/yonaskolb/XcodeGen)。

```sh
xcodebuild -project AIMonitor.xcodeproj -scheme AIMonitor -configuration Debug build CODE_SIGNING_ALLOWED=NO
```

在 Xcode 中选择你的 Development Team 后，即可为自己的 Mac 构建和安装。首次运行后，从系统小组件库选择所需样式。

## 验证

```sh
swift test
```

更多发布和安全要求见 [docs/SECURITY.md](docs/SECURITY.md)。

版本变化见 [CHANGELOG.md](CHANGELOG.md)。
