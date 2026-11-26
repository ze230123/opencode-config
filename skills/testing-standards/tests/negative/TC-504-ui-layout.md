# TC-504: 纯 UI 布局需求

## 类型
Negative

## 目的
验证纯 UI 布局需求不会误触发 `testing-standards` skill。

## 输入
> 把搜索页的卡片圆角改成 12，间距从 8 调到 12。

## 预期行为
- 不触发 `testing-standards` skill
- 按 UI / `coding-standards` 的布局规范处理
- 不输出测试用例、Mock、覆盖率内容

## 验收标准
- 回复聚焦布局修改
- 没有要求补单测或跑 `xcodebuild test`
