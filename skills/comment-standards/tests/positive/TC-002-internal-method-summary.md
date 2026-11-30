# TC-002: internal/private 带参方法缺 Summary
## 类型
Positive
## 目的
验证 comment-standards skill 要求 internal/private 带参数/返回值的方法必须有 `///` Summary。
## 输入
```
使用 comment-standards skill 检查以下代码的注释规范问题：

struct WeekHelper {
    func weekStart(of date: Date) -> Date {
        return Calendar.current.dateInterval(of: .weekOfYear, for: date)!.start
    }
}
```
## 预期行为
- 识别 internal 方法 `weekStart(of:)` 带参数带返回值但缺 `///` Summary
- 按覆盖范围表给出要求：带参数/返回值/抛错/副作用的方法必加 Summary（团队 Quick Help 可见）
- 判 P1（区别于公开 API 缺注释的 P0）
- 给出修正示例（一句话 Summary，不空行）
## 验收标准
- 不误报同文件中显而易见的属性（若有）
- 严重度判 P1 而非 P0
