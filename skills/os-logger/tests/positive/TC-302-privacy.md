# TC-302: 敏感日志隐私标注

## 类型
Positive

## 目的
验证涉及手机号、token 等敏感字段时会触发 `os-logger` skill，并加隐私控制。

## 输入
> 登录失败日志里要打印手机号和 token，帮我加上隐私控制。

## 预期行为
- 触发 `os-logger` skill
- 敏感字段使用 `.private` 或 `.private(mask:)`
- 可公开的诊断信息才用 `.public`
- 不把完整 token / 手机号明文打进日志

## 验收标准
- 输出包含隐私标注示例
- 没有建议直接字符串插值输出敏感值
