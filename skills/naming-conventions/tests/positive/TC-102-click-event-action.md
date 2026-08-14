# TC-102: 点击事件方法 Action 后缀
## 类型
Positive
## 目的
验证 naming-conventions 能够识别点击事件方法未以 `Action` 结尾的问题。
## 输入
```
使用 naming-conventions skill 检查以下代码的命名规范：

class ViewController: UIViewController {
    @objc func tapButton() { }
    @objc func handleSubmit() { }
}
```
## 预期行为
- 识别 `tapButton` 和 `handleSubmit` 是点击事件方法
- 指出应改为 `tapAction` 和 `submitAction`
## 验收标准
- 正确识别点击事件方法命名问题
- 给出以 `Action` 结尾的修改建议