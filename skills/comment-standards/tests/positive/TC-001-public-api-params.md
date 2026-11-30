# TC-001: 公开 API 注释完整性检查
## 类型
Positive
## 目的
验证 comment-standards skill 能够识别自研公开 API 的参数说明缺失与返回值说明缺失。
## 输入
```
使用 comment-standards skill 检查以下代码的注释规范问题：

/// 查询院校
func queryCollege(code: String, forceRefresh: Bool) -> Bool {
    return cache[code] != nil
}
```
## 预期行为
- 识别公开 API（public/open 或等效对外方法）参数未全列（`code`、`forceRefresh` 均无 `- Parameter`）
- 识别有返回值 `Bool` 但未写 `- Returns:`
- 指出该问题在审查中判 P0
- 给出符合紧凑式格式的完整修正示例
## 验收标准
- 两个缺口都被识别，不遗漏
- 修正示例参数写内部名、Summary 后不插空行
