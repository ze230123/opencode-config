# TC-506: 日志改造需求

## 类型
Negative

## 目的
验证日志规范需求不会误触发 `testing-standards` skill。

## 输入
> 把登录模块的 print 全部换成 os.Logger，并加上隐私标注。

## 预期行为
- 不触发 `testing-standards` skill
- 触发 `os-logger` skill，按 Logger 创建、subsystem/category、隐私标注规范处理
- 不输出测试用例设计

## 验收标准
- 回复聚焦日志迁移
- 没有要求补单测或跑测试命令
