# Agents 说明文档

> 本文档整理项目所有 Agent 的提示词要点、触发方式与工作逻辑。
>
> **单一事实源约定**：各 Agent 的完整工作逻辑、约束、规则以 `.opencode/agents/*.md` 与 `.opencode/workflow.md` 为准；本文档是人类说明书，只保留总览、触发方式与提示词示例，不复述细节。发现两者不一致时，以 agent 文件为准并修正本文档。
>
> **版本：** 本文档按 OpenCode V2 编写（`permissions` 列表、`providers`、`mcp.servers`、`capabilities.input`）。

---

## 零、Agent 配置体系与定位（2026-11-25 建立）

> 本章是配置体系的单点总览：每个文件「应该的定位」与「改动落点」。机器执行的约束以各文件本体为准，本章只做导览。

### 注入矩阵

| 文件 | 定位 | 注入方式 | 改动时机 |
|---|---|---|---|
| `opencode.json` | 接线盒（装配清单 + MCP） | — | 增删注入项 / MCP |
| `AGENTS.md` | 项目说明书——这是个什么项目 | OpenCode 按工作目录自动注入，本仓全部会话（含 subagent） | 项目结构 / 命令 / 路径变化 |
| `PROFILE.md` | 人格说明书——AI 是谁、为谁服务（偏好 / 红线 / 裁决） | `opencode.json` `instructions` 强制注入 | 用户偏好 / 裁决变化 |
| `.opencode/workflow.md` | 流程法规——活儿怎么流转（通道 / 状态 / 命名） | 同上强制注入 | 流程变化 |
| `.opencode/agents/*.md` | 岗位说明书——subagent 职责边界 | 各 agent 启动时加载自身定义 | 职责调整 |
| `.opencode/skills/*/SKILL.md` | 技术规范手册——代码怎么写才对 | `skill` 工具显式按需加载 | 规范变化 |
| `MEMORY.md` | 战例档案——踩过什么坑 | **不注入**，顶部索引 → grep 按需读 | 踩坑实时记录（格式见 `MEMORY.example.md`） |
| `.opencode/agents-guide.md`（本章） | 新人教材——团队怎么用这套体系 | **不注入**，纯人读 | 体系变化时同步 |

分层逻辑：**注入层**（AGENTS + PROFILE + workflow，低频变化、每会话固定约 200 行）→ **按需层**（skills + MEMORY，用了才花 token）→ **文档层**（agents-guide / docs / README，agent 不读）。

### 改动落点判别树

| 要加的东西 | 落点 |
|---|---|
| 任意 iOS 项目适用的规范 | skill 通用区 |
| 本项目的实测值 / 惯例结论 | `MEMORY.md`「项目版值」（skill 只留占位与指针） |
| 坑的机制 / 过程 / 诊断细节 | MEMORY.md（结论同时提炼进 skill，原文留档） |
| 每个会话必须知道的项目事实 | AGENTS.md |
| 与用户个人相关的偏好 / 红线 / 裁决 | PROFILE.md |
| 流程 / 协作规则 | workflow.md |
| 团队想了解 agent 体系 | 本章（只导览不复述约束） |

三条设计原则：① **单一事实源**——机读约束本体在人读文档只留镜像与指路；② **人机分轨**——agent 不读的文件越少越好；③ **一个问题只有一个归属文件**——改配置按上表找位置，不重复不漂移。

---

## 一、工作流约束 — `.opencode/workflow.md`

`.opencode/workflow.md` 是工作流约束文件，通过 `opencode.json` 的 `instructions` 注入所有 Agent 系统上下文。它定义了：

- 核心原则、Agent 协作流程图（含需求澄清前置环节与直通道）、职责边界
- 需求澄清与通道判定（主 Agent 职责）、Plan 状态生命周期、强制闭环与 review 轮次上限
- 上下文预算、证据规则、目录/命名/归档的硬约束（细则在 `work/README.md`）

**与 AGENTS.md 的区别：**
- `.opencode/workflow.md` — 团队通用的工作流**约束**（由 `init.sh` 复制，Agent 必须遵守）
- `AGENTS.md` — 项目特定的**上下文**（由 `opencode /init` 生成，描述项目架构、命令、约定）
- 两者不冲突：workflow.md 在 `.opencode/` 目录内，AGENTS.md 在项目根目录，各自独立

**初始化流程：** `init.sh` 复制 workflow.md 到 `.opencode/` 并将其加入 `instructions`；之后 `opencode /init` 生成的 AGENTS.md 只包含项目特定内容，不会覆盖或干扰工作流约束。

### 需求澄清与通道判定（主 Agent 职责）

完整规则见 `.opencode/workflow.md` 第三节。要点：**先澄清**（目标/边界/验收三点判定，须可观察可复测；不清则集中追问 ≤5 问 × ≤2 轮；2 轮后改走「假设 + 风险 + 建议」；澄清结论卡回显确认，作为 plan「需求背景」输入）→ **再判通道**（轻量改动走直通道，功能/重构走 Plan 通道）；用户明确指令优先（「直接改」/「出 plan」）。

| 示例场景 | 提示词 |
|------|------|
| 指定直通道 | `设置页标题文案改成「通用」，直接改` |
| 指定 Plan 通道 | `这个 bug 涉及多模块，先规划再改` |

### 证据规则（第七节）

完整规则见 `.opencode/workflow.md` 第七节。要点：plan 里的**数字用命令现查、脚本实跑、示例可验证、门禁能失败**；无法执行的标 `⚠️ 未执行`，不得作为验收门禁。纯注释 / 文档 / 格式化任务禁用自动 fix，删除行按「授权改动清单」白名单判定。

**交接机械校验：** 主 Agent 派 coder / reviewer 前跑 `Scripts/check_handoff.sh`（plan 状态 / 目录内最高版本 / 角色门禁机器校验；脚本随 init.sh 安装至项目 `Scripts/`），非 0 退出禁止派发。

---

## 二、Agent 总览

| Agent | 类型 | 模型 | 权限 | 核心职责 |
|-------|------|------|------|---------|
| **planner** | subagent | 继承 primary | 读写+执行 | 调研代码库，输出开发计划 |
| **annotater** | subagent | 继承 primary | 编辑+禁止 bash | 批注审查计划，推动完善 |
| **coder** | subagent | 继承 primary | 读写+执行 | 按 plan 逐项实施代码与单元测试 |
| **reviewer** | subagent | 继承 primary | 读写+执行 | 逐项验收（含执行测试、抽查用例），创建 review 文档 |
| **image-reader** | subagent | 需用户配置视觉模型 | 只读+禁止 bash | 读取分析图片，UI 截图分析、OCR、差异比对 |
| **explore** | 内置 | 继承 primary | 只读 | 快速搜索代码库 |
| **general** | 内置 | 继承 primary | 读写+执行 | 通用多步骤任务 |

> 子代理默认在 frontmatter 不指定 `model`，继承调用它的 primary agent 模型。唯一例外是 **image-reader**：`init.sh` 会按需注入视觉模型；非交互下发时已有 `model` 保持不动，未注入则继承 primary（primary 必须支持视觉）。若需固定其他 agent 的模型，在 agent 文件加 `model: <provider/model-id>`。

### 配置层级

| 位置 | 路径 | 说明 |
|------|------|------|
| **全局** | `~/.config/opencode/agents/*.md` | 所有项目可用，个人通用 |
| **项目** | `.opencode/agents/*.md` | 仅当前项目，团队共享，同名覆盖全局 |

Agent 和 Skill 在全局与项目中各放一份，项目级跟随 git 团队共享，全局级个人独立项目自动可用。

---

## 三、Plan Agent — 计划制定

### 触发方式

- 用户要求制定计划、规划功能、编写 plan、技术方案设计时触发
- 只要求调研、输出 research 文档时触发（只写 research，不写 plan）
- reviewer 把 P1 遗留退回、需要创建后续 plan 时触发

### 不要触发

- 代码实施、批注审查、review 收尾

### 工作逻辑

```
调研（research 文档）→ 规划（plan 文档）→ 等待用户审核（不执行代码）
只调研模式：调研（research 文档）→ 停，等用户决定是否规划
P1 后续 plan：创建 work/active/{模块}/{功能}-followup/plan-v1.0.0.md
```

> 完整工作流程、模板选择、Plan 必含章节、升版入口约束详见 `.opencode/agents/planner.md`；research 模板 `work/template/research_template.md`。

### 提示词示例

> **原则**：说清「做什么」和「边界」，不说「怎么做」（实现方式留给 plan）。
> 一句话太模糊，Agent 会猜需求，容易方向跑偏浪费批注轮次。

**新功能规划（推荐格式）：**

```
帮我规划「搜索历史」功能：
- 用户在搜索页可查看最近 20 条搜索记录
- 支持单条删除和一键清空
- 点击记录回填到搜索框并触发搜索
- 需要持久化存储，App 重启后保留
```

**其他场景：**

| 场景 | 提示词 |
|------|--------|
| 重构规划 | `规划日志模块重构：替换所有 print/os_log 为 os.Logger，保持现有日志点不遗漏，新增隐私标注` |
| 带版本号 | `给 v2.0.0 版本规划：设置页增加多语言切换，支持中/英/繁体，实时切换无需重启` |
| 只调研 | `先调研项目中日志模块的现状，输出 research 文档` |
| 指定模板 | `用 Swift Feature 模板规划这个功能` |
| 追加需求 | `在现有 plan 基础上，补充离线缓存的需求：无网络时展示缓存数据，恢复网络后自动同步` |

---

## 四、Annotate Agent — 批注循环

### 触发方式

- 用户要求批注 plan、审查计划、纠正假设、补充约束、画流程图解释、标记 don't implement yet 时触发
- 用户对已批注的 plan 说「执行」时触发放行校验；注意「执行」不等于启动 coder

### 不要触发

- 代码实施、review 收尾、调研、plan 编写

### 工作逻辑

```
读取 plan → 按模板章节逐项审查 → 写入批注 → 用户决策 → 原地修正（轮内不升版）
   └→ 全部已决策且放行 → 状态改「实施中」+ 有实质修正则升修订号产生新文件
```

> 批注类型标记、决策标记表、1-6 轮循环规则、放行升版与干净度校验详见 `.opencode/agents/annotater.md`。

### 提示词示例

**触发批注：**

> **原则**：指定 plan 路径 + 审查方向，比笼统的「审查一下」更高效。
> 不指定方向时 Agent 会全量审查，指定方向可聚焦、减少无关批注。

**可用审查方向：**

| 方向 | 说明 | 适用场景 |
|------|------|---------|
| 需求完整性 | 遗漏场景、边界条件、优先级 | 需求刚理清，怕有遗漏 |
| 架构合理性 | 模块划分、依赖关系、扩展性 | 新模块或架构变更 |
| 数据模型 | 字段完整性、关系设计、持久化方案 | 涉及数据存储 |
| 并发安全 | 线程安全、数据竞争、actor 隔离 | 多线程/异步操作 |
| 性能 | 时间复杂度、内存占用、批量操作 | 大数据量、高频操作 |
| API 兼容性 | 接口变更、向后兼容、迁移策略 | 改动已有公开接口 |
| 实施可行性 | 路径准确性、步骤顺序、依赖关系 | plan 即将执行 |
| 边缘异常 | 空值、网络失败、权限拒绝 | 需要健壮性保障 |
| 测试覆盖 | 必测逻辑是否有对应用例、测试环境是否可执行、是否只写手工验证 | 涉及业务逻辑/数据模型/重构 |

**提示词示例：**

| 场景 | 提示词 |
|------|--------|
| 启动批注 | `批注 work/active/Search/search-history/plan-v1.0.0.md` |
| 指定审查方向 | `批注这个 plan，重点看数据模型和并发安全` |
| 多方向组合 | `批注这个 plan，看架构合理性 + API 兼容性` |
| 画流程图 | `plan 里搜索历史的去重流程有点绕，画个流程图解释一下` |
| 补充约束 | `批注时注意补充离线场景的约束条件` |
| 标记暂不实施 | `批注这个 plan，第三方登录部分标记 don't implement yet` |
| 多轮深入 | `上一轮批注已处理，再审一遍，重点看边缘异常` |

**决策回复（对话方式）：**

| 场景 | 提示词 |
|------|--------|
| 全部采纳 | `没问题，下一轮` |
| 部分采纳 | `🔴 第3条我不同意，原因是… 🟡 第5条调整成… 其他 OK` |
| 推翻否决 | `否决那条不用换方案，按原方案来，因为…` |
| 补充新发现 | `再加一条：这里要考虑离线场景` |
| 直接拍板执行 | `执行` — annotater 做干净度校验；通过后状态改实施中并返回最新 plan 路径，再由主 Agent 调 coder |

**决策回复（内联方式，直接写在 plan 中）：**

```
> 🔴 批注：UserDefaults 不支持线程安全，多线程写入会丢数据
> ✅ 采纳 — 改用 Keychain + actor

> 🔴 否决：用遍历查找性能太差
> ❌ 不同意 — 数据量小，遍历够用

> 🟡 补充：需要考虑离线场景
> ✏️ 调整 — 本期只做缓存读取，离线写入放 v2

> ⏸️ don't implement yet：OAuth 第三方登录
> ✅ 同意
```

---

## 五、Coder Agent — 计划实施

### 触发方式

- 用户要求实施 plan、写代码、implement it all、mark completed 时触发（plan 状态须为 `实施中`；「执行」先走 release 放行）

### 不要触发

- plan 编写、批注审查、review 收尾、调研

### 工作逻辑

```
前置检查（按 plan 状态分流，非「实施中」拒绝；确认是最新版本）
→ 加载 Skill（强制）
→ 逐 Step 实施（实现 → 补/更新单测 → 编译 + `xcodebuild test` + SwiftLint → 标记完成）
→ plan 状态改「review 中」→ 输出实施报告（含测试结果）→ 主 Agent 立即调 reviewer
```

> 状态分流表（含 review 打回修复模式：先升修订号新文件再修复）、实施原则、约束详见 `.opencode/agents/coder.md`。
> 单测由 coder 随实现写，不留到 review 阶段补；测试代码写法遵循 `testing-standards` skill；项目无 test target 时按 plan 的降级方案执行并在报告注明。

### 提示词示例

| 场景 | 提示词 |
|------|--------|
| 启动实施 | `实施 work/active/Search/search-history/plan-v1.0.0.md`（plan 状态须为实施中；「执行」会先走 release 放行校验） |
| 继续实施 | `implement it all, mark completed, don't stop` |
| 从某步开始 | `从 Step 3 开始执行这个 plan` |
| 修复打回 | `修复 work/active/Search/search-history/plan-v1.0.0.md 的 review 打回问题` |
| 补单测 | `这个改动的单测不够，按 plan 的测试方案补齐并跑通` |

---

## 六、Review Agent — 审核与 Review 收尾

### 触发方式

- 用户要求实施后验收、review 收尾、验收检查、测试验收、遗留问题管理、签收判定、归档时触发

### 不要触发

- 代码实施、代写测试代码、plan 编写、调研

### 工作逻辑

```
读取最新 plan + 核对代码库实施结果 → 三板斧（编译 / Lint / 测试）
→ 抽查用例是否覆盖变更逻辑（缺失/凑数 → P1 回 coder）
→ 创建 review 文档 → P0/P1/P2 分级 + 双向同步
→ 签收判定（P0/P1 未关闭打回；关闭则签收）
→ P1 需后续处理：退回主 Agent 调 planner 建 follow-up plan，路径记录后才签收
→ 归档（保留最终 plan + review + research，文件夹移入 work/archive/）+ 按 MEMORY.example.md 沉淀
```

> 打回后 coder 会升 plan 修订号；新 review 必须与新版 plan 同版本，并继承上一版未关闭问题。

> 三板斧命令、问题分级、签收条件、双向同步、归档规则详见 `.opencode/agents/reviewer.md` 与 `.opencode/workflow.md` 第五、八节；同一需求 review 满 3 轮（一次 reviewer 调用并产出 review 文档 = 1 轮）仍未签收时，主 Agent 停止自动往返并交用户裁决。
> 需要独立测试报告时使用 `work/template/test_report_template.md`，失败项同步进 review 遗留问题。

### 提示词示例

> **原则**：指定 plan 路径，可选加关注重点，让 Agent 验收更有针对性。

| 场景 | 提示词 |
|------|--------|
| 启动 review | `review work/active/Search/search-history/plan-v1.0.0.md` |
| 指定重点 | `review 这个 plan，重点关注数据持久化那步的实现` |
| 只跑三板斧 | `跑一下编译、lint、测试` |
| 检查测试覆盖 | `review 这个 plan，重点看测试用例是否覆盖变更逻辑` |
| 查看遗留问题 | `search-history 的 review 里有哪些遗留问题还没关？` |
| 签收判定 | `这个 plan 可以签收了吗？` |
| 代码审查 | `对这次改动做代码审查，重点看命名规范和 MARK 分段` |

---

## 七、Explore Agent — 代码库探索

### 触发方式

- 需要快速搜索文件、查找代码关键词、回答代码库结构问题时触发
- 支持三种彻底度：quick / medium / very thorough

### 工作逻辑

1. 按指定的彻底度搜索代码库
2. 通过 glob 模式查找文件
3. 通过 regex 搜索代码内容
4. 汇总发现并回答问题

### 提示词示例

| 场景 | 提示词 |
|------|--------|
| 查找类定义 | `UserManager 类在哪里定义的？` |
| 搜索引用 | `哪些文件引用了 NetworkService？` |
| 了解架构 | `项目的网络层是怎么组织的？` |
| 查找模式 | `找出所有遵循 ViewModelType 协议的类` |
| 定位 bug | `搜索所有 force unwrap 的地方` |
| 快速确认 | `Search 模块下有哪些文件？` |

彻底度可通过措辞控制：
- 快速：`快速找一下 XXX 在哪`
- 中等：`帮我看看 XXX 相关的代码`
- 深入：`彻底搜索整个项目中所有跟 XXX 相关的内容`

---

## 八、General Agent — 通用任务

### 触发方式

- 需要执行多个并行工作单元、研究复杂问题、执行多步骤任务时触发

### 工作逻辑

1. 接收任务描述
2. 可并行执行多个子任务
3. 汇总结果返回

### 提示词示例

| 场景 | 提示词 |
|------|--------|
| 并行调研 | `同时调研 News 模块和 Profile 模块的数据层实现` |
| 复杂任务 | `把这三个模块的日志都迁移到 os.Logger，输出对比报告` |
| 多步骤操作 | `汇总 work/active/ 下所有 plan 的状态，输出清单` |
| 批量处理 | `给这三个文件都加上 MARK 分段注释` |

---

## 九、Image Reader Agent — 图片读取分析
### 触发方式

- 用户要求读取图片、分析截图、提取图片文字、比对 UI 前后差异时触发
- 用户消息带图片附件或图片文件名时触发（主 agent 模型不支持视觉，附件会变成 `does not support image input` 报错占位符——此时主 agent 必须委派本 agent，不得只回复「不支持」）

### 不要触发

- 代码实施、plan 编写、批注审查、review 收尾、视频处理

### 模型配置

> **必须配置支持视觉的模型才能正常工作。** 子代理默认继承调用它的 primary agent 模型，若该模型不支持视觉则本 agent 无法工作，需在项目或全局配置中显式指定 `model`：

```yaml
# .opencode/agents/image-reader.md 或 ~/.config/opencode/agents/image-reader.md
model: <provider/model-id>
```

> OpenCode V2 从全局配置 `providers.*.models` 读取模型，按 `capabilities.input` 是否包含 `image` 判断视觉能力。`init.sh` 安装时会交互注入并标注 `[视觉]`；`--all-skills` 或无 tty 时跳过，继承 primary。
>
> 选择建议：优先带 `[视觉]` 标注的模型；只有文本输入的模型（如 `glm-5.3`）不能用于读图。

### 工作逻辑

```
定位图片（路径/目录/批量）→ Read 工具读取（失败按分支处理，不臆测内容）
→ 按意图选分析维度（内容描述 / UI 分析 / OCR / 差异比对）
→ 结构化 markdown 返回主 agent（不写文件）
```

> 支持格式、失败处理分支、约束详见 `.opencode/agents/image-reader.md`。
> 精确取色与配色分析请用专业设计工具，本 agent 不做颜色维度分析（LLM 看图估色不准）。

### 提示词示例

| 场景 | 提示词 |
|------|--------|
| 图片描述 | `分析这张图片 Screenshots/settings.png` |
| UI 分析 | `分析这张 UI 截图的设计布局和组件` |
| 文字提取 | `提取这张截图里的所有文字` |
| 差异比对 | `对比 before.png 和 after.png 的差异` |
| 批量分析 | `分析 Screenshots/ 目录下所有截图` |

---

## 十、端到端流程提示词示例

以「搜索历史」功能为例，展示从调研到签收的完整提示词：

```
# Step 0 · 需求澄清（主 Agent）
> 追问后的补充：搜索页只展示最近 20 条，需要持久化
> 通道判定：新功能 → Plan 通道

# Step 1 · 调研
> 调研一下搜索模块的代码现状，输出 research 文档

# Step 2 · 规划
> 帮我规划「搜索历史」功能：
> - 用户在搜索页可查看最近 20 条搜索记录
> - 支持单条删除和一键清空
> - 点击记录回填到搜索框并触发搜索
> - 需要持久化存储，App 重启后保留

# Step 3 · 批注（第 1 轮）
> 批注 work/active/Search/search-history/plan-v1.0.0.md

# Step 3 · 批注（决策）
> 🔴 第3条我不同意，其他 OK，下一轮

# Step 3 · 批注（第 2 轮）
> 再审一遍，重点看边缘情况

# Step 3 · 批注（拍板执行）
> 执行
> （annotater 做干净度校验：全部已决策 → 状态改实施中，有实质修正则升修订号并返回最新 plan 路径；有未决策项 → 列出待处理，先决策再执行）

# Step 4 · 放手执行
> implement it all, mark completed, don't stop
> （coder 完成后把 plan 状态改 review 中）

# Step 5 · 测试 + Review 收尾
> （主 Agent 收到 coder 完成报告后立即调 reviewer）
> review work/active/Search/search-history/plan-v1.0.0.md
> （reviewer 负责三板斧中的编译 / Lint / 测试）

# Step 6 · 打回修复（如有 P0/P1）
> 修复 review 打回问题
> （coder 升修订号 → 修复 → 状态改 review 中 → 主 Agent 立即再调 reviewer）

# Step 7 · 签收归档
> 这个 plan 可以签收了吗？
> （reviewer 确认 P0/P1 关闭、P1 后续 plan 已创建后，保留最终 plan + review + research 并归档）
```

---

## 十一、高频失效模式

| 模式 | 典型症状 | 拦截点 |
|------|---------|--------|
| 写死可现算事实 | 计划 / 文档里的版本、行数、清单过期 | 证据规则·规则 2 |
| 未执行的脚本当门禁 | 门禁跑出「通过」但事实错误 | 证据规则·规则 1 / 4 + reviewer 负向测试 |
| 机械判定破坏纯改动 | 「删除行必须为 0」导致假失败 | 授权改动清单 + reviewer 白名单判定 |
