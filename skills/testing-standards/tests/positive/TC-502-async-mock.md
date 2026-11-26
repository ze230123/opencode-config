# TC-502: 异步与 Mock 测试设计

## 类型
Positive

## 目的
验证异步接口 / 依赖隔离相关的测试请求会触发 `testing-standards` skill。

## 输入
> 有个 ViewModel 调接口加载列表，怎么写单测？网络层是协议注入的。

## 预期行为
- 触发 `testing-standards` skill
- 用 `SearchAPIStub` 之类的协议替身替代真实网络
- `async` 测试直接 `await`，不套 `XCTestExpectation` + `wait`
- 说明成功、失败、空列表三类用例
- 提到 MainActor 隔离、超时与 flaky 排查

## 验收标准
- 断言针对状态 / 输出，而不是只验证 mock 调用次数
- 没有 `sleep` 或真实网络依赖
- 用例结构与命名符合规范
