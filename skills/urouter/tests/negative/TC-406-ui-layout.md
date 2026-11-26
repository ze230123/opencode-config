# TC-406: UI 布局需求

## 类型
Negative

## 目的
验证纯 UI 布局需求不会误触发 `urouter` skill。

## 输入
> 把订单卡片的标题改成两行，右侧加一个箭头图标。

## 预期行为
- 不触发 `urouter` skill
- 应交给 UI / `coding-standards` 的布局规范
- 不输出路由 Path / Routable / Transition 内容

## 验收标准
- 回复聚焦布局与控件
- 没有出现路由改造建议
