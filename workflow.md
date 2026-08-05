# Agents 工作流约束

> 本文件通过 `opencode.json` 的 `instructions` 注入所有 Agent 系统上下文。

---

## 一、核心原则

严禁无 plan 写代码 | 模块隔离推进 | plan 必经批注循环 | 实施后必须 review 收尾

## 二、Agent 协作流程

```
用户需求
   │
   ▼
┌─ Plan Agent ─────────┐
│  调研 → 输出 plan.md  │    状态：规划中
└────────┬─────────────┘
         │
         ▼
┌─ Annotate Agent ──────────────────┐
│  批注循环（1-6 轮）                │    状态：规划中
│  用户决策 → 原地清理 plan.md       │
│  「执行」→ 干净度校验              │
│    有未决策批注 → 拒绝，列出待处理  │
│    全部已决策 → 状态改为实施中      │
└────────┬──────────────────────────┘
          │
          ▼
┌─ Coder Agent ──────────────────────┐
│  加载 Skill → 按 plan 实施          │    状态：实施中
│  implement it all / mark completed │
└────────┬───────────────────────────┘
          │
          ▼
┌─ Review Agent ────────────────────┐
│  三板斧 → 创建 review 文档         │    状态：review 中
│  问题分级 → 双向同步               │
│  签收 / 打回                      │
└───────────────────────────────────┘
```

## 三、Agent 职责边界

| Agent | 允许 | 禁止 |
|-------|------|------|
| **planner** | 调研、输出 plan.md | 代码实施、批注、review |
| **annotater** | 批注审查、修正 plan | 代码实施、review、编写 plan |
| **coder** | 按 plan 实施代码 | 编写 plan、批注、review |
| **reviewer** | 验收、创建 review 文档 | 代码实施、编写 plan |
| **adr** | 提炼架构决策、生成 ADR 草稿、维护 ADR 索引 | 代码实施、plan 编写、批注、review、动业务代码 |

**主 Agent 规则：**
- 收到批注决策时，必须传给 annotater 子代理执行修正，不得自行修改 plan
- **收到「执行」类指令（执行 / implement it all / 放手执行等）时**，必须先调 annotater 做干净度校验与清理；annotater 返回「已就绪」（状态 `实施中` + 批注轮次 `已完成`）后才能调 coder。未就绪时告知用户未决策项，不调 coder
- 每个阶段只调用对应的 subagent，不跨阶段调用
- 启动 subagent 前先发通知，让用户知道哪个 agent 即将工作
- reviewer 签收后若 review 文档带「📌 ADR 候选」标记，主 agent 自动启动 adr agent 生成草稿（属 review 尾部延伸，不算跨阶段）

## 四、Plan 状态生命周期

```
规划中 → 实施中 → review 中 → 已完成 → 归档
                 ↑          │
                 │  review 打回
                 └──────────┘

任一阶段 → 已废弃（需求砍掉 / 方向全错，不再推进）
```

| 状态 | 触发者 | 含义 |
|------|-------|------|
| 规划中 | planner | plan 还在写，未开始实施 |
| 实施中 | annotater 批注完成 | 可以放手执行 |
| review 中 | reviewer | 实施完成，等待或正在 review |
| review 打回 | reviewer（发现 P0/P1） | 需回去修复 |
| 已完成 | reviewer（签收通过） | 所有 P0/P1 问题已关闭 |
| 已废弃 | 用户 | 需求砍掉或方向全错，不再推进；plan 留在原处或归档，不删文件 |
| 归档 | reviewer（签收后顺手） | plan+review 移到 `archive/yyyy_MM/`，根目录只留进行中的 |

**归档规则**：
- 归档时机：reviewer 签收"已完成"后，把 plan + 对应 review 移到 `plans/archive/yyyy_MM/` 与 `reviews/archive/yyyy_MM/`（按签收月份）
- 根目录：只放进行中的（规划中 / 实施中 / review 中），已完成的不留根目录
- 路径引用：plan/review 互引**只写文件名**，不写相对路径，归档后靠 grep 定位，引用永不失效
- 找回：归档文件已进 git，`git show <commit>:plans/archive/yyyy_MM/plan-xxx.md` 可找回
- 索引：`plans/INDEX.md` 维护全量（含归档）一行一 plan，reviewer 签收归档时同步更新索引

## 五、工作流触发规则

| 用户意图 | 触发 Agent |
|---------|-----------|
| 制定计划、规划功能、编写 plan | planner |
| 批注 plan、审查计划、补充约束 | annotater |
| 执行 plan、implement it all | annotater（干净度校验+清理）→ coder |
| 修复 review 打回问题 | coder（修复模式） |
| 审核、review 收尾、验收 | reviewer |
| 记录架构决策、生成 ADR、提炼技术选型 | adr（review 尾部延伸） |

## 六、上下文管理

- **让 subagent 做重活**：代码探索、文件读取、搜索等交给 subagent，主 agent 只看摘要
- **不重复读文件**：同一文件不要在主 agent 和 subagent 中都完整读取
- **任务描述精简**：调用 subagent 时只传目标 + 关键约束 + 必要路径，不传完整对话历史或大段代码
- **Subagent 只返回摘要**：结论 + 关键决策 + 文件路径，详细内容写入对应文件

## 七、目录结构

```
plans/
├── research/                          # 调研文档
│   ├── research-{功能名}-v{版本号}.md     # 与 plan 绑定（有开发 plan）
│   └── research-{功能名}.md          # 想法/探索阶段（无 plan）
├── plan-{功能名}-v{版本号}.md             # 计划文档（进行中）
├── archive/                           # 归档目录（按签收月份）
│   └── yyyy_MM/
│       └── plan-{功能名}-v{版本号}.md
├── INDEX.md                           # 全量索引（含归档，签收归档时同步）
└── template/                          # 模板目录

reviews/
├── review-{功能名}-v{版本号}.md           # 功能收尾（必须）
├── code-review-{功能名}-v{版本号}.md      # 代码审查（按需）
├── archive/                           # 归档目录（按签收月份）
│   └── yyyy_MM/
│       └── review-{功能名}-v{版本号}.md
└── template/                          # 模板目录

docs/adr/                              # 架构决策记录（按需创建）
├── README.md                          # ADR 索引
└── {编号}-{短标题}.md                 # ADR 文档
```

## 八、命名规范

### 文件命名

| 文件类型 | 格式 | 示例 |
|---------|------|------|
| 计划文档 | `plan-{功能名}-v{版本号}.md` | `plan-search-history-v1.md` |
| 功能收尾 Review | `review-{功能名}-v{版本号}.md` | `review-search-history-v1.md` |
| 代码审查 | `code-review-{功能名}-v{版本号}.md` | `code-review-search-history-v1.md` |
| 调研（有 plan） | `research-{功能名}-v{版本号}.md` | `research-search-history-v1.md` |
| 调研（想法阶段） | `research-{功能名}.md` | `research-behavior-analysis.md` |

### 版本号规则

**格式**：`v{版本号}`，`{版本号}` 为**递增整数**，从 `1` 起：`v1`、`v2`、`v3`…

> 不使用语义化版本（`v1.0.0` / `v1.2.0` 之类）。理由：计划文档无外部消费者，破坏性边界不清晰，且与下方"review 打回原地改、不升版本"规则冲突。

**升版本号**（同功能名下，版本号 +1 产生新文件）：
- 新需求规划
- 重构规划
- 重大方向迭代（推翻原方案重写）

**不升版本号**（原地修改当前版本文件）：
- review 打回修复
- 批注循环修正
- 实施过程中补细节、修订步骤

**plan 与 review 对齐**：`review` / `code-review` / `research` 文件版本号必须与关联 plan 一致

**与 App 版本无关**：plan 版本号是功能自身的迭代号，不等于 App 发版号；如需关联 App 版本，在 plan 头部「目标 App 版本」字段标注，不影响文件名
