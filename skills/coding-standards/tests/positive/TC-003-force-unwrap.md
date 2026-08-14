# TC-003: 强制解包检查
## 类型
Positive
## 目的
验证 coding-standards 能够识别代码中的 `!` 强制解包问题。
## 输入
```
使用 coding-standards skill 检查以下代码的编码规范问题：

class UserService {
    var currentUser: User!
    
    func getUserName() -> String {
        return currentUser.name!
    }
}
```
## 预期行为
- 识别 `currentUser: User!` 和 `currentUser.name!` 的强制解包
- 建议使用 `guard let` 或 `if let` 安全解包
## 验收标准
- 正确识别强制解包问题
- 给出安全解包建议