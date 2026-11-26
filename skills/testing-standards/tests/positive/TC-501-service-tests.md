# TC-501: 为 Service 补单元测试

## 类型
Positive

## 目的
验证「给业务逻辑补单测」的请求会触发 `testing-standards` skill，并按规范产出用例。

## 输入
> 给 SearchHistoryService 补单测，覆盖新增、去重、删除和空输入。

## 预期行为
- 触发 `testing-standards` skill
- 用例按 `test_{方法}_{场景}_{期望}` 命名，测试类为 `SearchHistoryServiceTests`
- 覆盖正常、边界（空输入/空集合）、错误分支，每例至少一个明确断言
- 依赖用 Stub / InMemory 实现隔离，不使用真实 DB
- 给出 `xcodebuild test` 执行命令

## 验收标准
- 用例可独立运行、无共享可变状态
- 没有 `sleep`、真实网络、当前时间等不确定依赖
- 没有只测 getter 或无断言的凑数用例
