# TC-006: MARK 分段（应转出）
## 类型
Negative
## 目的
验证 comment-standards skill 不处理 MARK 分段规范，正确转出。
## 输入
```
使用 comment-standards skill 检查以下代码的 MARK 分段是否符合规范：

class ViewController: UIViewController {
    // MARK: LifeCycle
    // mark: - public
}
```
## 预期行为
- 不以本 skill 名义判定 MARK 大小写 / 顺序 / 分段模板问题
- 声明 MARK 分段属 coding-standards skill 范围并转出
## 验收标准
- 不展开 MARK 规范内容
- 明确指出应使用 coding-standards skill
