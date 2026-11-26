# TC-304: UI 布局需求

## 类型
Negative

## 目的
验证纯 UI 布局需求不会误触发 `os-logger` skill。

## 输入
> 把设置页的卡片圆角改成 12，阴影调浅一点。

## 预期行为
- 不触发 `os-logger` skill
- 应交给 UI / `coding-standards` 的布局规范
- 不输出 Logger / subsystem / 隐私标注内容

## 验收标准
- 回复聚焦布局修改
- 没有出现日志改造建议
