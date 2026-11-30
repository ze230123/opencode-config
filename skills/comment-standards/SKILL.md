---
name: comment-standards
description: "Swift 注释规范（独立于 coding-standards）。覆盖 /// 文档注释格式（紧凑式、参数写内部名、自研公开 API 参数全列、Returns/Throws）、注释覆盖范围（公开 API 必加；internal/private 带参方法必加 Summary）、价值密度决策树、注释随代码动、审查严重度建议。USE FOR: 写文档注释、补注释、注释规范检查、review 注释维度。DO NOT USE FOR: 代码风格与 SwiftLint（见 coding-standards）、命名（见 naming-conventions）、MARK 分段（见 coding-standards）。"
license: MIT
metadata:
  author: youzy
  version: "1.0.0"
  scope: core
---

# Swift 注释规范

> 本 skill 从 `coding-standards` 独立而来，是注释的**唯一**规范来源：何时加、写什么、什么格式、审查怎么判。审查检查表见 `work/template/code_review_template.md` §六。

## 1. 覆盖范围（谁必须写）

| 成员 | 规则 | 理由 |
|------|------|------|
| public/open 类/结构体/枚举/协议及其公开成员 | `///` **必加**，参数**全列**，有返回值必写 `- Returns:` | API 契约，调用方看不到实现；同时是 `Scripts/doc_params.py` 门禁口径 |
| internal/private **带参数 / 返回值 / 抛错 / 副作用**的方法 | `///` Summary **必加**；参数语义不自解释时补 `- Parameter(s):` | 团队协作：Quick Help（⌥点击）直接可见，读实现不用跳转 |
| internal/private 属性、无参简单方法 | 仅当类型/语义不直观时加 | 价值密度 |
| 显而易见的属性（`var name: String`、同名字段纯数据模型） | **不加** | 加了是噪音 |
| 纯转发 `override`（只调 super）、纯 delegate/dataSource 方法、`@IBOutlet` | **不加** | 代码自身已表达；DocC/门禁口径也排除 |

> **何时加 `///`（决策树）**：
> 1. public/open 成员？ → **必须加**（含参数全列与 Returns）
> 2. internal/private 方法，且带参数 / 返回值 / 抛错 / 副作用？ → **加 Summary**（参数说明按语义自解释程度取舍）
> 3. 类型/语义不直观（自定义类型属性、业务约束、边界条件）？ → 加，说明意图与约束
> 4. 显而易见 / 纯转发 / 纯 IBOutlet？ → 不加

## 2. `///` 文档注释格式（紧凑式）

```swift
/// 按院校代码查询详情并返回是否命中缓存
/// - Parameter code: 院校代码
/// - Parameter forceRefresh: 是否跳过缓存强制请求
/// - Returns: 是否查询成功（false 含网络失败与无数据两种情况）
/// - Throws: `CollegeError.invalidCode` 当 code 为空或格式非法时抛出
func queryCollege(code: String, forceRefresh: Bool) throws -> Bool
```

| 规则 | 说明 |
|------|------|
| **紧凑式（不插空行）** | Summary 一句话后**紧跟** `- Parameter(s):`，中间不空行；与 `- Returns:` / `- Throws:` 之间同样不空行。全库统一风格，也避免把 `file_length` 400 行预算烧在空行上 |
| Summary 一句话 | ≤150 字符，中文，描述行为而非复述名称；不写链接与其他符号名 |
| **参数名写内部名** | `func scrollToRow(at indexPath:)` → 写 `indexPath:`，不写 `at:` |
| **自研公开 API 参数必须全列** | 系统协议实现（`webView(_:...)`、`tableView(_:...)` 等）与系统类覆写（`draw(_:)` 等）可不列，口径同 `Scripts/doc_params.py` 排除清单 |
| 有返回值必写 `- Returns:` | 返回 `Void` 的不写；返回 `nil` 的含义在 Returns 里说明 |
| `throws` / `rethrows` 必写 `- Throws:` | 写清什么情况抛、抛什么错误 |
| 各段最多一个 | 一个注释里 `- Returns:` / `- Throws:` 只能出现一次（DocC 定义重复行为未定义） |
| 多段落参数说明 | 第二段缩进 4 空格（与参数名首字母对齐） |
| 注释紧贴声明 | `///` 与声明之间只允许夹 `@属性`，不允许空行；`@available` 等写在 `///` **之上**（否则 DocC 取不到注释） |
| 引用本模块符号 | 用双反引号 `` `SomeClass` ``，DocC 渲染为可点击链接 |
| DocC 关键字英文 | `- Parameter` / `- Returns` / `- Throws` / `- Note`，首字母大写 |

## 3. 好坏示例

<!-- snippet: skip （示例含省略实现与注释标注，不是可编译单元） -->
```swift
// ✅ 好：公开 API，参数全列，内部名，紧凑式
/// 把分页数据追加到已有列表并去重
/// - Parameter items: 新一页数据
/// - Parameter deduplicate: 是否按 id 去重（默认 true）
/// - Returns: 实际追加的条数（去重后的净增量）
func append(items: [College], deduplicate: Bool = true) -> Int

// ✅ 好：internal 方法带参，Summary + 必要的参数说明
/// 计算指定日期所在周的周一
/// - Parameter date: 任意时区的日期，内部先转为 UBase.timeZone 再计算
func weekStart(of date: Date) -> Date

// ❌ 坏：复述名称（无效注释）
/// 用户名
var username: String

// ❌ 坏：写了外部标签、参数没全列、Summary 后插空行
/// 查询院校
///
/// - Parameter at: 索引        ← 外部标签，DocC 不识别
func college(at index: Int, keyword: String) -> College  ← keyword 漏列、缺 Returns
```

## 4. 方法内部 `//` 注释

| 规则 | 说明 |
|------|------|
| `//` 后保留一个空格 | `// 过滤已关闭的选项` |
| 内部逻辑、分段、Hack 处使用 | 复杂逻辑加分段注释；兼容 hack 写清背景 |
| 中文优先 | 专有名词与关键字保持英文 |
| 禁止注释代码 | 无用代码直接删除，git 保留历史 |

## 5. 注释随代码动

| 规则 | 说明 |
|------|------|
| 代码删 → 注释一并删 | 不保留孤儿注释 |
| 签名变 → 参数文档同步改；逻辑变 → 行为说明同步改 | 注释与代码不一致即误导 |
| 历史决策/业务上下文注释 | 保留原因信息（如「此处用 Keychain 因多线程安全」），可调整位置不丢内容 |
| 注释自包含 | 禁止引用外部文档/计划文档/决策编号；有引用须转为内联业务描述 |
| 原注释有误 | 下方追加 `// 纠正：` 说明，不直接改写 |

## 6. 审查严重度建议（reviewer / code review 口径）

| 违规 | 级别 |
|------|------|
| 自研公开 API 缺 `///`、参数未全列、有返回值缺 `- Returns:`、参数名误用外部标签 | **P0** |
| internal/private 带参方法缺 `///` Summary | **P1** |
| 注释复述类型与名称、注释与代码不一致、孤儿注释、混入 plan/批注内容 | **P0**（既有口径不变） |
| 格式瑕疵（多空行、关键字大小写、多段落缩进） | **P2** |
