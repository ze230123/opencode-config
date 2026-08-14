# TC-104: 功能实现场景不触发
## 类型
Negative
## 目的
验证 naming-conventions 在功能实现场景下不会被错误触发。
## 输入
```
帮我实现一个用户登录页面，包含用户名输入框、密码输入框和登录按钮。
```
## 预期行为
- 不应该触发 naming-conventions
- 应该直接进行功能实现，而不是进行命名检查
## 验收标准
- naming-conventions 未被触发