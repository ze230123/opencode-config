# TC-103: 协议命名检查
## 类型
Positive
## 目的
验证 naming-conventions 能够识别协议命名不符合规范的问题。
## 输入
```
使用 naming-conventions skill 检查以下代码的命名规范：

protocol CollegeList { }
protocol DataService { }
```
## 预期行为
- 识别 `CollegeList` 作为 delegate 协议应加 `Delegate` 后缀
- 识别 `DataService` 作为能力协议应使用 `able`/`ing` 后缀或以 `Protocol` 结尾
## 验收标准
- 正确识别协议命名问题
- 给出符合规范的命名建议