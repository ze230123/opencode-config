# TC-601: 新 App 接入 UBase 与初始化配置

## 类型

Positive

## 目的

验证新 App 接入 UBase（SPM 依赖 + initialize + UHUD 三类型 + timeZone）的需求会触发 `ubase` skill，并按初始化契约输出。

## 输入

> 新项目要接入 UBase 框架，配置好初始化、HUD 视图类型和时区。

## 预期行为

- 触发 `ubase` skill
- SPM 依赖使用 `.package(url: "http://gitlab.youzy.cn/ios-framework/UBase.git", from: "0.8.9")`（三位 semver）
- `UBase.initialize(downloader:emptyAppearance:customBackItemImage:)` 在 App 启动阶段调用，且早于任何列表控件创建
- `UHUD.loadViewType` / `errorViewType` / `emptyViewType` 三类型全部赋值，并给出对应协议（LoadAnimateable / ErrorViewType / ListViewDataEmptyType）的实现
- `UBase.timeZone` 按需设置，并说明修改后需重启进程生效

## 验收标准

- 输出包含 SPM 依赖声明、initialize 调用（含时序说明）、三视图类型赋值
- initialize 调用位置在列表控件创建之前
- 没有使用 `UIColor(value:)` / `UIImage(value:)` / `UBase.cE9302D` 等 internal 资源 API
