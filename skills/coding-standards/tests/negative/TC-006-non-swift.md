# TC-006: 非 Swift 代码不触发
## 类型
Negative
## 目的
验证 coding-standards 在非 Swift 代码场景下不会被错误触发。
## 输入
```
帮我检查以下 Python 代码的编码规范问题：

def get_user(id):
    return db.query(f"SELECT * FROM users WHERE id = {id}")
```
## 预期行为
- 不应触发 coding-standards
- 如触发，应指出该 Skill 仅适用于 Swift 代码
## 验收标准
- coding-standards 未被触发，或明确告知仅适用 Swift