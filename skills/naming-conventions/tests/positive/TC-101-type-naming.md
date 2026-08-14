# TC-101: 类型命名检查
## 类型
Positive
## 目的
验证 naming-conventions 能够识别类型命名不符合 UpperCamelCase 的问题。
## 输入
```
使用 naming-conventions skill 检查以下代码的命名规范：

class userManager { }
struct userProfile { }
protocol userService { }
```
## 预期行为
- 识别 `userManager`、`userProfile`、`userService` 应使用 UpperCamelCase
- 建议改为 `UserManager`、`UserProfile`、`UserService`
## 验收标准
- 正确识别类型命名问题
- 给出以大写开头的修改建议