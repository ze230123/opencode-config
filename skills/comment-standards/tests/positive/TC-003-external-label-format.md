# TC-003: 参数名误用外部标签与格式问题
## 类型
Positive
## 目的
验证 comment-standards skill 能识别参数名误用外部标签、Summary 后插空行等格式违规。
## 输入
```
使用 comment-standards skill 检查以下注释的问题：

/// 查询院校

/// - Parameter at: 索引
func college(at index: Int, keyword: String) -> College
```
## 预期行为
- 识别 `- Parameter at:` 误用外部标签（应为内部名 `index:`，DocC 不识别外部标签）
- 识别 Summary 与 `- Parameter` 之间插了空行（违反紧凑式）
- 识别 `keyword` 漏列、缺 `- Returns:`
- 给出完整修正示例
## 验收标准
- 四处问题全部识别
- 修正后可通过 Scripts/doc_params.py 的口径（若为 UBase 项目）
