# OpenCode Skill 验证方案

本文用于规范 OpenCode Skill 的开发、验证、评审和回归流程，可直接作为团队内部的 Skill 验证规范使用。

## 1. 目的

为了确保 OpenCode Skill 在实际使用过程中能够：

- 被 OpenCode 正确发现和加载
- 在正确的场景下触发
- 按照 Skill 定义的规则执行
- 在不适用的场景下不误触发
- 修改后不会破坏已有能力
- 能够由不同开发人员按照统一标准进行验证

Skill 验证不能只验证「能否加载」，而应该验证完整的行为。

## 2. 验证范围

Skill 验证包含以下 6 个核心阶段：

```
┌──────────────────────┐
│ 1. 静态结构验证       │
├──────────────────────┤
│ 2. Discovery 验证     │
├──────────────────────┤
│ 3. Trigger 验证       │
├──────────────────────┤
│ 4. Behavior 验证      │
├──────────────────────┤
│ 5. Negative 验证      │
├──────────────────────┤
│ 6. Regression 验证    │
└──────────────────────┘
```

完整流程：

```
Skill 编写
    ↓
静态检查
    ↓
Discovery
    ↓
Trigger
    ↓
Behavior
    ↓
Negative
    ↓
Regression
    ↓
Code Review
    ↓
发布
```

## 3. 测试目录

测试用例存放在本仓库的 `skills/<name>/tests/` 下，仅仓库内使用，`init.sh` 不分发到目标项目。

```
skills/
├── coding-standards/
│   ├── SKILL.md
│   └── tests/
│       ├── positive/
│       ├── negative/
│       └── regression/
│
├── naming-conventions/
│   ├── SKILL.md
│   └── tests/
│       ├── positive/
│       ├── negative/
│       └── regression/
│
└── ...
```

## 4. SKILL.md 静态检查

### 4.1 基础格式

```yaml
---
name: swift-code-review
description: Review Swift code according to project coding standards.
license: MIT
metadata:
  author: youzy
  version: "1.0.0"
---
```

检查项：

| 检查项 | 要求 |
|--------|------|
| 文件名 | `SKILL.md` |
| Skill 目录 | 与 Skill 对应 |
| `name` | 必须存在 |
| `description` | 必须存在，含 `USE FOR` 和 `DO NOT USE FOR` |
| `license` | 必须存在 |
| `metadata.author` | 必须存在 |
| `metadata.version` | 必须存在 |
| `metadata.scope` | 必须存在：`core` = 每个 plan 必须声明，`domain` = 按需；缺省按 `domain` |
| `name` 格式 | 小写字母、数字和 `-` |

示例：

```
swift-code-review     ✅
coding-standards      ✅
swift_code_review     ❌
Swift-Code-Review     ❌
```

### 4.2 自动化脚本

仓库提供 `scripts/verify-structure.sh` 自动执行静态检查：

```bash
bash scripts/verify-structure.sh
```

脚本会同时检查：每个 Skill 至少 3 个 Positive + 3 个 Negative 用例、跨文件 skill/模板引用是否存在、agent 是否使用 V2 `permissions`、模板是否出现伪状态、上下文预算/归档策略是否落实、skill 是否写死具体项目值。缺测试或悬空引用会直接失败（不再是警告）。

脚本末尾会调用 `scripts/check-snippets.sh`，抽取 `SKILL.md` / `references/*.md` 中的 ```swift 代码块用 `swiftc` 检查：

- 默认 `swiftc -parse`（语法）
- 标 `<!-- snippet: typecheck -->` 的块执行 `swiftc -typecheck`（类型，可捕获 API 误用）
- 标 `<!-- snippet: skip -->` 的块跳过（伪代码 / 依赖项目类型的片段）

> 注意：这只能证明示例「能编译」，不能证明「规范正确」。Trigger / Behavior / Negative / Regression 仍需按本文档在对话中执行。

## 5. Discovery 验证

### 5.1 验证目的

确认 OpenCode 能够发现并加载 Skill。

在 OpenCode 对话中执行：

> 使用 coding-standards skill。

验证：

- Skill 是否能够被发现
- Skill 是否能够被加载
- 是否存在路径错误
- SKILL.md 是否能够正常解析
- Skill 名称是否正确

### 5.2 验证结果

**PASS** — Skill 可以被发现、加载，SKILL.md 正常解析

**FAIL** — 出现以下情况之一：Skill 不存在、无法加载、无法解析、名称错误、路径错误

Discovery 未通过时，不进入后续测试。

## 6. Trigger 验证

Trigger 验证用于确认 Skill 是否在正确的场景下被使用。至少需要覆盖：

1. 明确触发
2. 隐式触发
3. 不应该触发
4. 边界场景

### 6.1 明确触发

在 OpenCode 对话中执行：

> 请使用 coding-standards 检查下面的代码。

预期：触发 coding-standards

### 6.2 隐式触发

> 帮我检查一下这个 Swift 类有没有问题。

预期：应该使用 coding-standards

### 6.3 不应该触发

> 帮我写一个 Swift UIViewController。

如果 coding-standards 只负责代码审查，则不应该触发。

### 6.4 边界场景

> Swift 编码规范是什么意思？

需要根据 Skill 的实际定位判断是否应该触发。

## 7. Behavior 验证

Trigger 正确并不代表 Skill 正确。Skill 已成功加载，但 AI 没有按照 Skill 中定义的规则执行，仍然应该判定为失败。

### 示例

假设 coding-standards 要求：
1. 检查命名
2. 检查并发
3. 检查代码结构
4. 检查注释
5. 输出问题列表
6. 不直接修改代码

测试代码：

```swift
class userManager {
    var data: [String: Any] = [:]
    func getData() {
        print(data)
    }
}
```

Skill 至少应该识别：
- 类型命名问题
- 代码结构问题
- 日志问题

并且按照 Skill 规定的格式输出。

## 8. Negative 验证

Negative Test 用于验证 Skill 在不适用的场景下不会错误执行。

### 示例

Skill：coding-standards

测试：

> 帮我写一个 Swift 网络请求。

如果当前需求是代码生成，而不是代码审查，coding-standards 不应该被错误应用。

### 为什么必须测试 Negative

如果只测试「应该触发 → PASS」，容易出现任何 Swift 请求都触发 coding-standards 的错误触发。当项目中的 Skill 越来越多时，可能产生 Skill 误触发、冲突、输出规则互相覆盖、Agent 行为不稳定等问题。

正向测试和反向测试都必须存在。

## 9. Regression 验证

Skill 修改后必须进行回归测试。

```
v1
 ↓
TC-001 PASS
TC-002 PASS
TC-003 PASS

修改 Skill → v2

必须重新验证：
TC-001
TC-002
TC-003
```

不能只验证新增功能。

### 历史问题必须保留

如果之前发现 Issue #001（Swift 命名场景错误识别），修复后不应该删除测试，应该增加 `regression/issue-001.md`，以后每次修改 Skill 都重新执行。

## 10. 测试用例分类

每个 Skill 至少维护三类测试：

| 目录 | 用途 |
|------|------|
| `positive/` | 验证 Skill 应该生效的场景 |
| `negative/` | 验证 Skill 不应该生效的场景 |
| `regression/` | 保存历史问题，防止回归 |

## 11. 测试用例格式

统一使用以下格式：

```markdown
# TC-001: <场景描述>
## 类型
Positive / Negative / Regression
## 相关 Issue
（仅 Regression 填写，如 Issue #001）
## 目的
<验证 Skill 能够做什么 / 不会做什么>
## 输入
```
<在 OpenCode 对话中输入的内容>
```
## 预期行为
- <期待 Skill 执行的行为>
- <期待 Skill 输出的结果>
## 验收标准
- <通过标准 1>
- <通过标准 2>
```

## 12. 测试执行

测试用例在 OpenCode 对话中执行。执行方式：

1. 加载对应 Skill
2. 按测试用例的「输入」发送对话
3. 观察 Skill 是否按「预期行为」执行
4. 对照「验收标准」判定 PASS / FAIL

### 推荐提示词

**全量验证一个 Skill：**

> 加载 coding-standards skill，然后依次读取 `skills/coding-standards/tests/positive/` 和 `skills/coding-standards/tests/negative/` 下所有测试用例，按每个用例的「输入」逐一执行，对照「验收标准」判定 PASS/FAIL，最后输出测试报告。

**批量验证所有 Skill：**

> 依次加载每个 Skill（coding-standards、naming-conventions、testing-standards、network、os-logger、urouter），读取其 `tests/positive/` 和 `tests/negative/` 下所有测试用例，逐一执行并判定 PASS/FAIL，最后汇总输出所有 Skill 的测试报告。

**快速单用例验证：**

> 加载 coding-standards skill，执行测试用例 `skills/coding-standards/tests/positive/TC-001-closure-weak-self.md`。

## 13. 测试结果记录

每次验证建议记录测试报告：

```markdown
# Skill Test Report
## Skill
coding-standards
## Version
2.1.0
## Date
2026-08-14
## Environment
- OpenCode: x.x.x
- Model: xxx
- OS: macOS
## Result
PASS
## Test Summary
| Category | Total | Pass | Fail |
|---|---:|---:|---:|
| Discovery | 1 | 1 | 0 |
| Positive | 5 | 5 | 0 |
| Negative | 5 | 5 | 0 |
| Regression | 3 | 3 | 0 |
## Issues
None
```

## 14. 验收标准

| 阶段 | 标准 |
|------|------|
| Discovery | 必须 100% PASS |
| Positive | 核心场景必须 100% PASS，建议通过率 ≥ 90% |
| Negative | 严重误触发 0 个，建议通过率 ≥ 90% |
| Regression | 必须 100% PASS，历史 Bug 不允许重新出现 |

## 15. Skill Review Checklist

Code Review 时统一检查：

### 基础
- [ ] SKILL.md 文件正确
- [ ] name 正确
- [ ] description 清晰
- [ ] Skill 职责单一
- [ ] 没有与现有 Skill 重复

### Discovery
- [ ] OpenCode 可以发现 Skill
- [ ] Skill 可以正常加载

### Trigger
- [ ] 明确触发测试通过
- [ ] 隐式触发测试通过
- [ ] Negative Test 通过
- [ ] 边界场景测试通过

### Behavior
- [ ] 核心规则能够正确执行
- [ ] 输出格式符合要求
- [ ] 没有违反 Skill 中的限制

### Regression
- [ ] 历史问题测试存在
- [ ] Regression 全部通过

### 文档
- [ ] 测试用例完整
- [ ] 验收标准明确
- [ ] 测试结果已记录

## 16. Skill 发布流程

新建 Skill：

```
创建 SKILL.md
    ↓
静态检查
    ↓
Discovery Test
    ↓
Positive Test
    ↓
Negative Test
    ↓
Regression Test
    ↓
Code Review
    ↓
发布
```

## 17. Skill 修改流程

已有 Skill 修改：

```
修改 SKILL.md
    ↓
分析影响范围
    ↓
更新测试用例
    ↓
Positive Test
    ↓
Negative Test
    ↓
Regression Test
    ↓
Code Review
    ↓
合并
```

**禁止**：只修改 SKILL.md 直接提交。

## 18. 最低落地要求

如果暂时不建立自动化 Benchmark，每个 Skill 至少要求：

```
一个 Skill
    │
    ├── SKILL.md
    │
    ├── Positive × 3
    │
    ├── Negative × 3
    │
    └── Regression × N
```

## 19. 核心原则

Skill 验证不是简单验证「这个 Skill 能不能加载？」，而是验证：

**Skill 是否在正确的场景下被正确使用，并且修改后不会破坏已有行为。**

验证体系：

| 验证项 | 解决的问题 |
|--------|-----------|
| Discovery | 能不能用 |
| Trigger | 什么时候用 |
| Behavior | 用得对不对 |
| Negative | 会不会乱用 |
| Regression | 修改后会不会变坏 |

最终验收标准：

```
Skill 可发现
    +
Skill 正确触发
    +
Skill 正确执行
    +
Skill 不误触发
    +
历史问题不复现
    =
Skill 验证通过
```