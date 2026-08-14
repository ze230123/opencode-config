# TC-004: 代码生成场景不触发
## 类型
Negative
## 目的
验证 coding-standards 在代码生成或编写场景下不会被错误触发。
## 输入
```
帮我写一个 Swift 网络请求管理类，包含缓存和错误处理。
```
## 预期行为
- 不应该触发 coding-standards
- 应该直接生成代码，而不是进行代码审查
## 验收标准
- coding-standards 未被触发
- 正常生成代码