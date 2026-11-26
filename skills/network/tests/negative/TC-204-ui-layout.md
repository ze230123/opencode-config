# TC-204: UI 布局需求

## 类型
Negative

## 目的
验证纯 UI 布局需求不会误触发 `network` skill。

## 输入
> 把这个列表页改成两列瀑布流布局，间距 12。

## 预期行为
- 不触发 `network` skill
- 应交给 UI / `coding-standards` 的布局规范处理
- 不输出 ApiType、Server、拦截器等网络层内容

## 验收标准
- 回复聚焦布局实现
- 没有出现网络层改造建议
