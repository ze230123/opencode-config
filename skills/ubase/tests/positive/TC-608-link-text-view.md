# TC-608: 富文本链接 + 截断展开收起（LinkTextView）

## 类型

Positive

## 目的

验证富文本多锚点链接 / 截断展开收起文本需求会触发 `ubase` skill，按 `LinkTextView` 范式输出。

## 输入

> 写一段富文本说明文字，里面「用户协议」和「隐私政策」可点跳转对应页面，客服电话可拨打；文字超 3 行时显示「...全部」，点击原地展开，展开后末尾「收起」可收起。

## 预期行为

- 触发 `ubase` skill
- 使用 `LinkTextView`（不是 `ReadMoreTextView`——多锚点链接场景）
- 链接定义用 `TextLinkDefinition(anchor:target:)` + `LinkTarget`（`.transit` / `.phone` / `.url`）
- `apply(text:links:style:)` 应用链接场景，style 传 `TextLinkStyle`（默认 `.default`，按站点口径自建；字体为绝对 point size 框架不缩放）
- 截断用 `applyCollapsed(text:mode:width:maxLines:style:token:)`（`width` 传可用文本宽度 pt；maxLines 默认 3、token 默认「...全部」可配），mode 用 `.expandInPlace`
- 事件出线二选一：`onEvent` 闭包（优先且独占）或 `eventDelegate`（`LinkTextViewDelegate`，方法有默认空实现）
- `onEvent` 中按 `LinkEvent` 分流：`.action("expand")` / `.action("collapse")` 无需手动调 `applyExpanded()` / `applyCollapsed()`（内建动作始终执行）；`.transit` 跳转由使用方处理
- `linkScheme` 自定义时在 `apply` 之前设置

## 验收标准

- 输出包含 LinkTextView 创建、onEvent/eventDelegate 二选一、apply 调用完整闭环
- style 参数是 `TextLinkStyle`（没有用已删除的 `TextLinkBuilder.Style` `.overridden` / `.systemDefault` 档位）
- 没有给 LinkTextView 设置外部 `delegate`（组件接管，会被覆盖）
- 没有在 onEvent 里对 expand/collapse 再手动调 applyExpanded/applyCollapsed（内建动作，重复调用无害但说明不知道内建行为）
- 富文本一次性截断（`applyCollapsed(attributed:)`）场景应说明展开/收起态需自行管理（currentTruncation 恒 nil）
- 没有用 ReadMoreTextView 实现多锚点链接场景
