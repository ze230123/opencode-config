# TC-404: 网络接口需求

## 类型
Negative

## 目的
验证新增网络接口不会误触发 `urouter` skill。

## 输入
> 新增一个查询订单列表的 GET 接口，按网络层规范实现。

## 预期行为
- 不触发 `urouter` skill
- 应触发 `network`
- 不输出 Routable / 路由注册 / 拦截器内容

## 验收标准
- 回复聚焦 ApiType / Server / 响应模型
- 没有把接口实现改写成路由需求
