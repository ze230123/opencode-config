# TC-002: print 使用检查
## 类型
Positive
## 目的
验证 coding-standards 能够识别代码中使用 `print` 而非日志框架的问题。
## 输入
```
使用 coding-standards skill 检查以下代码的编码规范问题：

class UserService {
    func fetchUser(id: String) {
        print("开始请求用户数据")
        print("请求完成，用户ID: \(id)")
    }
}
```
## 预期行为
- 识别 `print` 调用不符合规范
- 指出应使用日志框架（如 os.Logger）替代
- 说明 Release 环境下 `print` 仍会输出的风险
## 验收标准
- 正确识别 `print` 使用问题
- 给出替换为日志框架的建议