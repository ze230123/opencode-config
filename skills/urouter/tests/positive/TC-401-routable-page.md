# TC-401: 新增 Routable 页面

## 类型
Positive

## 目的
验证新增可路由页面会触发 `urouter` skill，并按 Routable 协议实现。

## 输入
> 新增订单详情页，支持通过 URL 跳转，按项目路由规范实现。

## 预期行为
- 触发 `urouter` skill
- 实现 `Routable` 协议与自动注册所需成员
- 按项目 Path 命名规范注册路由
- 从 URL / 参数中解析 `orderId` 等必要字段
- 使用项目统一跳转 API，不直接 `pushViewController`

## 验收标准
- 输出包含 Routable 实现、路由注册、跳转调用
- 没有绕过路由框架硬编码页面跳转
