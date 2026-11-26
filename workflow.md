# Agents 工作流约束

> 本文件通过 `opencode.json` 的 `instructions` 注入所有 Agent 系统上下文。

---

## 一、核心原则

需求先澄清再动手 | 轻量改动走直通道 | Plan 通道严禁无 plan 写业务代码 | 模块隔离推进 | plan 必经批注循环 | Plan 通道实施后必须 review 收尾 | 测试随实现编写，review 只验收不代写

## 二、Agent 协作流程

```
用户需求
   │
   ▼
┌─ 需求澄清（主 Agent）───────────────┐
│  需求不清晰 → 集中追问（≤2 轮）      │
│  通道判定：                          │
│    轻量改动 → 直通道（免 plan）      │
│    功能/重构 → Plan 流程             │
└────────┬───────────────────────────┘
          │
          ▼
┌─ Plan Agent ─────────┐
│  调研 → 输出 plan.md  │    状态：规划中
└────────┬─────────────┘
         │
         ▼
┌─ Annotate Agent ──────────────────┐
│  批注循环（1-6 轮）                │    状态：规划中
│  用户决策 → 原地修正（轮内不升版）   │
│  「执行」→ 干净度校验              │
│    有未决策批注 → 拒绝，列出待处理  │
│    全部已决策 → 状态改为实施中      │
│    有实质修正 → 升修订号新文件      │
│    输出：最新 plan 路径（主 Agent   │
│    必须用这个路径调 coder）         │
└────────┬──────────────────────────┘
          │
          ▼
┌─ Coder Agent ──────────────────────┐
│  加载 Skill → 按 plan 实施          │    状态：实施中
│  implement it all / mark completed │
│  每步补单测 → 跑 xcodebuild test    │
│  完成 → 状态改 review 中            │
└────────┬───────────────────────────┘
          │  主 Agent 必须立即调 reviewer（不等人催）
          ▼
┌─ Review Agent ────────────────────┐
│  三板斧 + 抽查用例覆盖             │    状态：review 中
│  创建 review 文档 → 问题分级 → 双向同步│
│  打回 → 主 Agent 立即调 coder      │
│  P1 转新 plan → 主 Agent 调 planner│
│  签收（归档）/ 打回                │
└───────────────────────────────────┘

直通道（轻量改动）：
主 Agent 直接实施（含相关单测）→ 编译 + lint + 相关测试 → 交付说明（免 plan / 免 review 文档）
```

## 三、需求澄清与通道判定（主 Agent 职责）

### 需求澄清

- 收到需求先做**清晰度判定**：目标（做什么）、边界（不做什么）、验收标准（怎么算完成），三点齐备才算清晰
- 不清晰 → 用 question 工具**一次性集中追问**，问题 ≤ 5 个，最多 2 轮；禁止挤牙膏式逐个问
- 禁止脑补需求直接进流程；追问的答案就是后续 plan 的「需求背景」输入
- bug 类需求自带截图 / 报错日志 / 复现步骤的，通常视为清晰，不追问

### 通道判定

| 通道 | 条件 | 流程 |
|------|------|------|
| **直通道（免 plan）** | 单点 bug 修复、文案/常量调整、UI 微调、注释补充、配置修改、不改变接口的重命名；预计改动 ≤ 3 个文件、不涉及数据模型/公开接口/跨模块 | 主 Agent 直接实施（涉及可测逻辑时补/更新单测）→ 编译 + lint + 相关测试 → 交付说明（改了什么、为什么、验证结果） |
| **Plan 通道** | 新功能、跨模块改动、重构、数据模型/公开接口变更、根因不明的复杂 bug | 走完整流程：planner → annotater → coder → reviewer |

- 用户明确指令优先：说「直接改 / 不用 plan」→ 直通道；说「规划 / 出 plan」→ Plan 通道
- 判定拿不准（如改动面无法预估）→ 先快速探查代码（explore）或问用户，再定通道
- 直通道完成后如发现改动面失控（超出 3 文件、动了数据模型/接口）→ 停下，回 Plan 通道补 plan
- **经验沉淀不断流**：直通道过程中踩坑（编译/构建/依赖/环境问题，找到原因或解法）→ 主 Agent 直接记入 `MEMORY.md`，与 Plan 通道 reviewer 沉淀同标准
- **直通道也要回归**：改动涉及可测逻辑时，补/更新相关单测并跑测试；纯文案/UI 微调至少编译 + lint，测试环境可用时跑相关 target

## 四、Agent 职责边界

| Agent | 允许 | 禁止 |
|-------|------|------|
| **planner** | 调研、输出 research.md 与 plan；探测测试环境并定义测试用例；为 P1 遗留创建后续 plan | 代码实施、批注、review |
| **annotater** | 批注审查、按决策修正 plan | 代码实施、review、从零编写 plan |
| **coder** | 按 plan 实施代码与单元测试（每步补/更新用例并跑测试）、实施完成转 `review 中` | 编写 plan、批注、review |
| **reviewer** | 验收、执行测试、抽查用例覆盖、创建 review 文档、归档 | 代码实施、代写测试代码、编写 plan（P1 后续 plan 交回 planner） |

**测试责任（Plan 通道）：**

| 角色 | 责任 |
|------|------|
| planner | 用 `xcodebuild -list` 或查找 `*Tests` target 探测测试环境；在 plan 写明测试 target、执行命令、用例清单与测试文件路径；无 test target 时写明降级方案与风险 |
| coder | 每个 Step 实现后同步补/更新单测（测试写法遵循 `testing-standards` skill），`xcodebuild test` 通过才标记完成；无环境按 plan 降级并在实施报告注明 |
| reviewer | 按 plan 命令执行测试，抽查用例是否覆盖变更逻辑；缺失或凑数用例记 🟠 P1 回 coder，不代写测试 |

> **测试范围基线**：必测——数据模型/编解码、ViewModel/Service/业务规则、纯函数工具、持久化与缓存、错误与边界分支；可不写单测——纯布局/动画、系统 API 薄封装、第三方 SDK 直调（需协议隔离后测适配层）。

**Skill 分级**：以各 `SKILL.md` 的 `metadata.scope` 为准——`core`（基础规范）每个 plan 必须声明，`domain`（专项）按改动面按需；未标注视为 `domain`。planner 写 plan 时枚举 `.opencode/skills/` 读取该字段，不写死清单。

**主 Agent 规则：**
- **先澄清后动手**：收到需求先按「三、需求澄清与通道判定」执行，不清晰就集中追问，禁止脑补需求直接进流程
- **直通道轻量改动**：主 Agent 直接实施，完成后编译 + lint + 相关测试验证，输出交付说明（改了什么、为什么、验证结果），不建 plan、不强制 review 文档；改动面失控时停下回 Plan 通道
- 收到批注决策时，必须传给 annotater 子代理执行修正，不得自行修改 plan
- **收到「执行」类指令（执行 / implement it all / 放手执行等）时**，必须先调 annotater 做干净度校验与清理；annotater 返回「已就绪」（状态 `实施中` + 批注轮次 `已完成`）后才能调 coder。未就绪时告知用户未决策项，不调 coder
- **annotater 升版后必须用最新路径**：annotater 返回最新 plan 路径时，主 Agent 只能用该路径调 coder，禁止把旧版本 plan 交给 coder
- **coder 完成 → 立即 review**：coder 报告实施完成后，主 Agent 必须立即调 reviewer，不得以「等用户说 review」为由停住；Plan 通道不允许跳过 review 收尾
- **reviewer 打回 → 立即修复**：reviewer 返回 P0/P1 打回后，主 Agent 必须立即调 coder 修复；coder 修复完成（状态改回 `review 中`）后，再立即调 reviewer，直到签收或用户明确叫停
- **P1 遗留必须落到后续 plan**：reviewer 判定 P1 需要「转入新 plan」时，主 Agent 必须调 planner 创建后续 plan 并记录路径；后续 plan 未创建前，reviewer 不得签收
- **状态值只使用标准值**：plan 头部只允许 `规划中 / 实施中 / review 中 / review 打回 / 已完成 / 已废弃`；P2 遗留写在备注或 `MEMORY.md`，禁止写成 `已完成（P2 遗留）` 等伪状态
- **涉及图片必须委派 image-reader**：主 agent 模型不支持视觉输入。用户消息含图片附件、图片文件名，或出现读图报错（`does not support image input`）时，禁止主 agent 直接读图、禁止只回复「不支持图片」了事，必须先定位图片实际路径（glob 搜项目根、`tmp/` 等临时目录）再调 image-reader 子代理读取分析
- 每个阶段只调用对应的 subagent，不跨阶段调用
- 启动 subagent 前先发通知，让用户知道哪个 agent 即将工作

## 五、Plan 状态生命周期

```
规划中 → 实施中 → review 中 → 已完成（签收后归档）
                 ↑          │
                 │  review 打回
                 └──────────┘

任一阶段 → 已废弃（需求砍掉 / 方向全错，不再推进；全量移入 work/archive/）
```

| 状态 | 触发者 | 含义 |
|------|-------|------|
| 规划中 | planner | plan 还在写，未开始实施 |
| 实施中 | annotater 批注完成 | 可以放手执行 |
| review 中 | coder（实施/修复完成） | 代码已交回；主 Agent 必须立即调 reviewer，等待或正在 review |
| review 打回 | reviewer（发现 P0/P1） | 需回去修复 |
| 已完成 | reviewer（签收通过） | 所有 P0/P1 问题已关闭；随后执行归档（见第九节） |
| 已废弃 | 用户（主 Agent 执行） | 需求砍掉或方向全错，不再推进；文件夹全量移入 `work/archive/{模块名}/`，不删文件 |

> `已完成（P2 遗留）` 不是状态：P2 可遗留，但 plan 头部仍写 `已完成`，P2 处置方式写在 review 备注并沉淀进 `MEMORY.md`。

## 六、工作流触发规则

| 用户意图 | 触发 Agent |
|---------|-----------|
| 需求不清晰、信息不足 | 主 Agent（集中追问，≤2 轮） |
| 单点 bug 修复、文案/UI 微调等轻量改动 | 主 Agent 直通道（免 plan） |
| 制定计划、规划功能、编写 plan | planner |
| 只调研、输出调研文档（不规划） | planner（调研阶段，产出 `research.md` 后停止） |
| 批注 plan、审查计划、补充约束 | annotater |
| 执行 plan、implement it all | annotater（干净度校验+清理）→ coder |
| coder 实施完成 | 主 Agent 立即调 reviewer（Plan 通道强制） |
| 修复 review 打回问题 | reviewer 打回 → 主 Agent 立即调 coder（修复模式） |
| 修复完成后的再次验收 | 主 Agent 立即再调 reviewer |
| 审核、review 收尾、验收、签收归档 | reviewer |
| 跑测试、出测试报告 | reviewer（三板斧中的测试项） |
| 补单元测试、写单测、测试覆盖不足 | coder（实施阶段；review 打回后按 P1 修复） |
| 代码审查（code-review 文档） | reviewer |
| P1 遗留转入后续 plan | reviewer 退回 → 主 Agent 调 planner 创建后续 plan |
| 废弃需求（砍掉 / 方向全错） | 主 Agent（plan 状态改「已废弃」，文件夹全量移入 `work/archive/`） |
| 读取/分析图片、截图分析、UI 比对、OCR 提取 | image-reader（主 agent 模型无视觉，必须委派） |

## 七、上下文管理

- **让 subagent 做重活**：代码探索、文件读取、搜索等交给 subagent，主 agent 只看摘要
- **不重复读文件**：同一文件不要在主 agent 和 subagent 中都完整读取
- **任务描述精简**：调用 subagent 时只传目标 + 关键约束 + 必要路径，不传完整对话历史或大段代码
- **Subagent 只返回摘要**：结论 + 关键决策 + 文件路径，详细内容写入对应文件
- **经验走 MEMORY.md**：planner 调研前先查 `MEMORY.md` 顶部索引；reviewer 签收归档前、主 Agent 直通道排障后按 `MEMORY.example.md` 格式写入，不要散落在对话里

## 八、目录结构

plan 与 review 不再分两个目录：**一个需求一个文件夹**，调研、计划、review 都在同一文件夹内；工作目录按「未归档 / 已归档」分为两个状态目录。

```
{项目根}/
├── AGENTS.md                                # 项目说明书（opencode /init 生成）
├── PROFILE.md                               # 个人偏好（init.sh 生成；加入 .gitignore，不共享）
├── MEMORY.md                                # 团队经验库（顶部索引，按需 grep）
└── work/                                    # 统一工作目录
    ├── active/                              # 进行中（未归档）
    │   └── {模块名}/                        # 项目实际模块名；跨模块/全局需求用 Common（改动面 ≥2 模块才用，可归单模块的禁止）
    │       └── {功能名}/                    # 一个需求一个文件夹
    │           ├── research.md              # 调研（唯一，无版本号；想法/探索阶段只有它）
    │           ├── plan-v{主.次.修订}.md      # 计划（升版产生新文件）
    │           ├── review-v{主.次.修订}.md   # 功能收尾 review（必须）
    │           ├── code-review-v{主.次.修订}.md  # 代码审查（按需）
    │           └── test-report-v{主.次.修订}.md  # 独立测试报告（按需）
    ├── archive/                             # 已归档
    │   └── {模块名}/{功能名}/
    │           └── plan-v{主.次.修订}.md    # 签收归档：只保留最终执行的 plan
    │                                        # 已废弃归档：全量文档原样移入
    └── template/                            # 模板目录
```

- 文件夹内文件名不带功能名前缀——目录已含「模块/功能」信息
- `research.md` 不升版：调研是活文档，随 plan 升版持续补充
- P1 遗留的后续 plan 新建需求文件夹 `work/active/{模块名}/{功能名}-followup/`，不与原需求混在一个文件夹里；后续 plan 路径必须记录在原 review 与 `MEMORY.md` 中

## 九、命名规范

### 文件夹命名

| 对象 | 格式 | 示例 |
|------|------|------|
| 需求文件夹 | `work/{active 或 archive}/{模块名}/{功能名}` | `work/active/Search/search-history` |
| {模块名} | 需求所属业务模块（UpperCamelCase，与项目模块一致） | `Search`、`Profile`、`Setting` |
| 跨模块/全局需求 | 模块名固定用 `Common`（全项目重构、基础设施改造）。**判定标准：改动面 ≥ 2 个模块或确属全局**；可归入单一模块的需求禁止用 `Common`，防止沦为不好归类的垃圾抽屉 | `work/active/Common/logger-refactor` |
| {功能名} | kebab-case 功能标识 | `search-history` |
| P1 后续 plan | 原功能名 + `-followup`（多个后续需求追加序号） | `search-history-followup` |

### 文件命名

| 文件类型 | 格式 | 示例 |
|---------|------|------|
| 计划文档 | `plan-v{主.次.修订}.md` | `plan-v1.0.0.md` |
| 功能收尾 Review | `review-v{主.次.修订}.md` | `review-v1.0.0.md` |
| 代码审查 | `code-review-v{主.次.修订}.md` | `code-review-v1.0.0.md` |
| 测试报告 | `test-report-v{主.次.修订}.md` | `test-report-v1.0.0.md` |
| 调研 | `research.md`（唯一，无版本号） | `research.md` |

### 版本号规则

**格式**：`v{主.次.修订}`，初始 `v1.0.0`，如 `v1.0.0`、`v1.2.0`、`v2.0.1`

**升版语义**（升版 = 产生新文件，旧文件不再修改，暂留待归档清理）：

| 段 | 时机 | 示例 |
|----|------|------|
| 主版本 `x.0.0` | 推翻原方案重写（原方向作废） | `v1.3.0` → `v2.0.0` |
| 次版本 `x.y.0` | 需求新增/变更、重构规划 | `v1.0.0` → `v1.1.0` |
| 修订版本 `x.y.z` | 批注采纳修正、review 打回修复、实施中补细节 | `v1.0.0` → `v1.0.1` |

**一个需求一个文件夹**：
- 需求的调研、计划、review 全在 `work/active/{模块名}/{功能名}/` 内，扩展需求不新开文件夹，在文件夹内升版本
- 同一文件夹同时间只存在一个「当前版本」plan，当前版本 = 文件夹内版本号最高的 plan（版本比较按语义逐段比较数值，禁止按文件名字典序——`v1.10.0` 高于 `v1.2.0`，字典序结论相反）
- 禁止同功能名开并行文件夹：需求扩展 → 升次版本；方向推翻 → 升主版本
- 升版产生新文件后，旧版本文件仅供追溯，禁止再修改；归档时统一清理

**归档**（reviewer 签收时执行）：
1. **先沉淀再归档**：按 `MEMORY.example.md` 的格式将有价值的经验写入 `MEMORY.md`，P2 遗留问题注明处置方式，P1 后续 plan 路径一并记录；research 的「结论与建议」（可行性结论、推荐方案理由、**备选方案为什么不选**）一并沉淀进 `MEMORY.md`——归档时 review / research 文档会被删除，不沉淀即丢失，尤其方案否决理由对后续同类需求有价值
2. **清理文件夹**：删除旧版本 plan 及 `research.md`、`review-*.md`、`code-review-*.md`、`test-report-*.md`，只保留最终执行的 plan（状态确认为 `已完成`；P2 遗留写在备注，不写在状态里）
3. **移动归档**：将文件夹整体移动到 `work/archive/{模块名}/`
4. 归档结果记入 reviewer 输出摘要（保留文件清单）

**plan 与 review 对齐**：`review` / `code-review` 文件版本号必须与关联 plan 一致，且与 plan 同目录；打回后 plan 升修订号，重新 review 产生对应新版本文档，旧文档归档时清理

**review 打回后的版本继承**：coder 修复前把 plan 升修订号（`v1.0.0 → v1.0.1`），reviewer 必须新建 `review-v1.0.1.md`，并把 `review-v1.0.0.md` 中未关闭的 P0/P1 逐条继承到新文档（保留原问题编号与状态）；禁止只建新文档、丢掉旧问题。

**P1 转新 plan**：reviewer 只能把需要后续处理的 P1 退回主 Agent，由主 Agent 调 planner 在 `work/active/{模块名}/{功能名}-followup/` 创建后续 plan；后续 plan 路径记录在原 review 与 `MEMORY.md` 后，原需求才允许签收。禁止在后续 plan 不存在时写「已转入新 plan」。

**与 App 版本无关**：plan 版本号是功能自身的迭代号，不等于 App 发版号；如需关联 App 版本，在 plan 头部「目标 App 版本」字段标注，不影响文件名
