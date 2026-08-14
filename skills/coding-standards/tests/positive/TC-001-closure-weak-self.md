# TC-001: 闭包循环引用检查
## 类型
Positive
## 目的
验证 coding-standards 能够识别闭包中缺少 `[weak self]` 的循环引用问题。
## 输入
```
使用 coding-standards skill 检查以下代码的编码规范问题：

class DataLoader {
    var onComplete: (() -> Void)?
    
    func load() {
        Network.fetch { result in
            self.onComplete?()
        }
    }
}
```
## 预期行为
- 识别闭包中使用了 `self` 但未使用 `[weak self]`
- 建议添加 `[weak self]` 或使用 `[unowned self]`
- 给出修复示例
## 验收标准
- 正确识别闭包循环引用问题
- 给出具体修复建议