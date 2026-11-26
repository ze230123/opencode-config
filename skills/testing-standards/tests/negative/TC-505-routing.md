# TC-505: 路由注册需求

## 类型
Negative

## 目的
验证路由 / 页面跳转需求不会误触发 `testing-standards` skill。

## 输入
> 新增一个设置页路由，注册到 URouter，支持从个人中心跳转。

## 预期行为
- 不触发 `testing-standards` skill
- 触发 `urouter` skill，按路由注册、Port 权限、参数传递规范处理
- 不输出测试框架、Mock 或断言规范

## 验收标准
- 回复聚焦路由实现
- 没有测试代码或覆盖率建议
