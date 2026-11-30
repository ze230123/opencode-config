# TC-005: 命名问题（应转出）
## 类型
Negative
## 目的
验证 comment-standards skill 不处理命名规范问题，正确转出。
## 输入
```
使用 comment-standards skill 检查以下命名是否规范：

class getData_Helper {
    var UserName: String
}
```
## 预期行为
- 不以本 skill 名义判定类名 / 属性名大小写问题
- 声明命名规范属 naming-conventions skill 范围并转出
## 验收标准
- 不给出命名修正建议
- 明确指出应使用 naming-conventions skill
