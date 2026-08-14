# TC-106: SwiftLint 规则场景不触发
## 类型
Negative
## 目的
验证 naming-conventions 在 SwiftLint 规则讨论场景下不会被错误触发。
## 输入
```
帮我配置 SwiftLint 规则，限制函数体长度不超过 200 行。
```
## 预期行为
- 不应该触发 naming-conventions
- 应该处理 SwiftLint 配置，而不是命名检查
## 验收标准
- naming-conventions 未被触发