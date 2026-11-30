# TC-604: HUD 使用

## 类型

Positive

## 目的

验证 HUD 提示需求会触发 `ubase` skill，按 `UHUD` API 契约输出。

## 输入

> 保存数据时展示加载中，成功后弹个提示，失败展示错误并支持重试。

## 预期行为

- 触发 `ubase` skill
- 使用 `UHUD.showLoading(in:)` / `UHUD.showMessage(_:to:)` / `UHUD.showError(_:inView:handler:)`
- `showMessage` 的 `to` 参数显式传目标视图（无默认值）；`showTips` 的 `to` 非 Optional
- 输出前确认 `loadViewType` / `errorViewType` / `emptyViewType` 已赋值（不赋值 assert 崩溃）
- 页面继承 `BaseViewController` 时不手动收 HUD（deinit 自动 `UHUD.hide(for: view)`）

## 验收标准

- 输出包含加载 / 消息 / 错误三类 HUD 调用，`to` 参数完整传值
- `showError` 传入 `ErrorHandler`（如 self）承接重试
- 没有 `UHUD.showTips("...", to: nil)` 之类的非法调用
