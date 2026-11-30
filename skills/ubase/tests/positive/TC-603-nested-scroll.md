# TC-603: 嵌套滚动页

## 类型

Positive

## 目的

验证嵌套滚动页（头部 + 横向分页 / 列表联动）需求会触发 `ubase` skill，按 Nestedable / NestedView / NestedScrollManager 范式输出。

## 输入

> 做一个页面：顶部是头视图，下面是横向分页的子列表，滑动时要嵌套联动。

## 预期行为

- 触发 `ubase` skill
- 自定义头视图遵守 `Nestedable`，显式提供 `contentOffset` 与 `superNestedView`（weak）
- `NestedView.addArrangedSubview(_:)` 组装子视图
- 页面继承 `BaseNestedViewController`（或 `BaseHeaderPageViewController`）连线 `nestedView`
- 需要手势放行时用 `ScrollView` 的 `ignoreGestureViews` / `NestedScrollManager.append(_:)`

## 验收标准

- 输出包含 Nestedable 遵守声明（含 contentOffset / superNestedView 两个必须自实现的成员）与 NestedView 组装
- 没有手写下发 contentOffset 联动逻辑（由 NestedView / NestedScrollManager 负责）
- `superNestedView` 使用 weak 修饰
