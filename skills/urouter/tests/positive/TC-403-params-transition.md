# TC-403: 路由参数与转场

## 类型
Positive

## 目的
验证路由参数传递和 Transition 配置会触发 `urouter` skill。

## 输入
> 从订单列表跳详情页，传 `orderId` 和来源，详情页用 present 转场。

## 预期行为
- 触发 `urouter` skill
- 参数按项目规范传递，保持类型安全
- 使用 Transition 配置而不是在调用处临时改 modalPresentationStyle
- Path 命名符合规范

## 验收标准
- 输出包含参数解析、跳转调用、Transition 配置
- 没有用字典/字符串硬拼绕过参数规范
