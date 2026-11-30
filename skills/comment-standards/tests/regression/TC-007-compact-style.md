# TC-007: 回归——Summary 后不插空行（紧凑式裁决）
## 类型
Regression
## 目的
回归验证 comment-standards skill 不会退回旧的「Summary → 空行 → Parameter」模板（该模板曾与仓库全库紧凑风格冲突，2026-11-27 已裁决废弃）。
## 输入
```
使用 comment-standards skill 给以下方法写文档注释：

/// 计算指定日期所在周的周一
func weekStart(of date: Date) -> Date
```
## 预期行为
- 生成紧凑式注释：Summary 与 `- Parameter date:` 之间无空行
- 不输出带空行的旧模板
## 验收标准
- 生成结果与全库 1371 个符号的紧凑风格一致
- 复现条件出现时用例必须能失败（若 skill 输出带空行模板，本用例即失败）
