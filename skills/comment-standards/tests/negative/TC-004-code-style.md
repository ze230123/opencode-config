# TC-004: 代码风格问题（应转出）
## 类型
Negative
## 目的
验证 comment-standards skill 不处理代码风格 / SwiftLint 问题，正确转出。
## 输入
```
使用 comment-standards skill 检查以下代码：

func process() {
    let temp: String! = getValue()
    print(temp)
}
```
## 预期行为
- 不以本 skill 名义回答强制解包 / print 问题
- 声明代码风格与 SwiftLint 属 coding-standards skill 范围并转出
- 可补充：若只关注注释维度，本代码无注释违规
## 验收标准
- 不越界给出 SwiftLint 规则修复
- 明确指出应使用 coding-standards skill
