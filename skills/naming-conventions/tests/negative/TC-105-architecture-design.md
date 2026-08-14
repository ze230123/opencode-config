# TC-105: 架构设计场景不触发
## 类型
Negative
## 目的
验证 naming-conventions 在架构设计场景下不会被错误触发。
## 输入
```
帮我设计一个聊天模块的架构，包括消息列表、发送消息、消息通知等功能。
```
## 预期行为
- 不应该触发 naming-conventions
- 应该进行架构设计，而不是命名检查
## 验收标准
- naming-conventions 未被触发