# work/ — 工作目录说明

> 面向人的完整规则。机器硬约束在 `.opencode/workflow.md` 第八节，本文档是它的展开；两者不一致时以 workflow 为准并修正本文档。
>
> **单一事实源（版本号 / 命名 / 归档）**：这三类细则的**正文只在本文件**；`workflow.md` 第八节与各 agent 定义只保留要点与指向本文件的指针。修改规则先改本文件，再同步各指针处要点，防止多处正文漂移。

## 目录结构

```
work/
├── active/                        # 进行中（未归档）
│   └── {模块名}/{功能名}/          # 一个需求一个文件夹
│       ├── research.md            # 调研（唯一，无版本号；想法/探索阶段只有它）
│       ├── plan-v{主.次.修订}.md    # 计划（升版产生新文件）
│       ├── review-v{主.次.修订}.md  # 功能收尾 review（必须）
│       ├── code-review-v{主.次.修订}.md  # 代码审查（触发条件见 reviewer.md）
│       └── test-report-v{主.次.修订}.md  # 独立测试报告（按需）
├── archive/                       # 已归档
│   └── {模块名}/{功能名}/
│       ├── plan-v{主.次.修订}.md    # 签收归档：保留最终执行的 plan
│       ├── review-v{主.次.修订}.md  # 签收归档：保留最终 review（审计证据）
│       ├── code-review-v{主.次.修订}.md  # 签收归档：保留最终 code-review（有则保留）
│       ├── research.md            # 签收归档：保留调研结论
│       └── ...                    # 已废弃归档：全量原样移入
├── metrics.tsv                    # 需求质量台账（归档时追加一行）
├── changelog/                     # 直通道变更留痕（按月一个文件，只追加）
│   └── YYYY-MM.md
└── template/                      # 模板（源模板覆盖更新；项目自定义模板保留）
```

项目根还有两个与工作流直接相关的文件：

| 文件 | 归属 | 说明 |
|------|------|------|
| `MEMORY.md` | 团队共享（进 git） | 经验库；顶部索引 + 按需 grep |
| `PROFILE.md` | 个人（init.sh 写入 `.gitignore`） | 名字 / 称呼 / 个人偏好；不随团队共享 |

## 文件夹命名

| 对象 | 格式 | 示例 |
|------|------|------|
| 需求文件夹 | `work/{active 或 archive}/{模块名}/{功能名}` | `work/active/Search/search-history` |
| {模块名} | 业务模块名，UpperCamelCase，与项目模块一致 | `Search`、`Profile`、`Setting` |
| 跨模块 / 全局需求 | 固定 `Common`（改动面 ≥2 模块或确属全局） | `work/active/Common/logger-refactor` |
| {功能名} | kebab-case | `search-history` |
| P1 后续 plan | 原功能名 + `-followup`（多个追加序号） | `search-history-followup` |

> 可归入单一模块的需求禁止用 `Common`，防止沦为不好归类的垃圾抽屉。

## 文件命名

| 类型 | 格式 | 示例 |
|------|------|------|
| 计划 | `plan-v{主.次.修订}.md` | `plan-v1.0.0.md` |
| 功能收尾 Review | `review-v{主.次.修订}.md` | `review-v1.0.0.md` |
| 代码审查 | `code-review-v{主.次.修订}.md` | `code-review-v1.0.0.md` |
| 测试报告 | `test-report-v{主.次.修订}.md` | `test-report-v1.0.0.md` |
| 调研 | `research.md`（唯一，无版本号） | `research.md` |

文件夹内文件名不带功能名前缀——目录已含「模块 / 功能」信息。

## 版本号

**格式**：`v{主.次.修订}`，初始 `v1.0.0`。升版 = 产生新文件，旧文件不再修改，暂留待归档清理。

| 段 | 时机 | 示例 |
|----|------|------|
| 主版本 `x.0.0` | 推翻原方案重写 | `v1.3.0` → `v2.0.0` |
| 次版本 `x.y.0` | 需求新增 / 变更、重构规划 | `v1.0.0` → `v1.1.0` |
| 修订版本 `x.y.z` | 批注采纳、review 打回修复、实施补细节 | `v1.0.0` → `v1.0.1` |

- 同一文件夹同时间只存在一个「当前版本」plan = 版本号最高者
- 版本比较按语义逐段比较数值，**禁止按文件名字典序**（`v1.10.0` 高于 `v1.2.0`，字典序相反）
- 禁止同功能名开并行文件夹：需求扩展升次版本，方向推翻升主版本
- 升版后旧文件仅供追溯，禁止再修改

**review 对齐**：`review` / `code-review` 版本号与关联 plan 一致、同目录。打回后 coder 升修订号，reviewer 必须新建对应版本 review，并把上一版未关闭的 P0/P1 逐条继承（保留编号与状态）。

**P1 转新 plan**：reviewer 只退回主 Agent，由主 Agent 调 planner 在 `{功能名}-followup/` 建后续 plan；路径记录到原 review 与 `MEMORY.md` 后才允许签收。

## 归档

reviewer 签收后执行：

1. **先沉淀**：按 `MEMORY.md` 顶部索引 + 条目格式写入有价值经验（P2 处置、P1 后续 plan 路径、research 的「结论与建议」含备选方案否决理由）
2. **自包含检查**：plan 不得依赖 `research.md` / `review-*.md` 的章节跳转；被引小节与「验收实测表（命令 + 输出 + 通过 / 不通过）」内联进 plan 附录。`research.md` 与最终 `review` 仍作为独立审计证据保留
3. **清理**：删除旧版 plan、中间版本 `review` / `code-review` / `test-report`；**保留最终 plan + 最终 review + 最终 code-review（有则保留）+ research**
4. **移动**：文件夹整体移到 `work/archive/{模块名}/`；已废弃需求全量移入，不删文件。删除 / 移动用 shell `rm` / `mv` 执行，操作前核对模块名与功能名，避免误动其他需求
5. **git 索引**：`work/` 进 git 时跑 `git add -A work/`，再 `git status --short -- work/` 确认无 `AD` 残留；只动索引、禁止提交，不对归档文件用 `git rm --cached`。`work/` 不入库（`git check-ignore -q work/`）时跳过
6. 归档结果写入 reviewer 输出摘要（保留文件清单）
7. **台账**：向 `work/metrics.tsv` 追加一行（一个需求一行，不覆盖）；`ann_miss`（漏报回灌）用主 Agent 归档前提供的下游缺口数，其余从 plan「附：批注台账」与 review 读取

## changelog/ — 直通道变更留痕

直通道（不经 plan）的每次交付**必须**在这里追加一条，作为团队可见的交付凭证——`tmp/` 不进 git，不作凭证。

- **文件**：`work/changelog/YYYY-MM.md`（按交付日期归月，只追加，不回头改写）
- **写入者**：主 Agent（QuickCoder / coder 只回证据，不写此文件）
- **粒度**：一次交付一条，不记过程、不记调试流水
- **进 git**：随 `work/` 一起提交，团队可查、可回溯

单条格式：

```markdown
### 2026-12-10 · [L1] AGENTS.md UITests 表述修正
- 文件：AGENTS.md（+2/-1）
- 验证：文档类，无需编译；grep 复核 4 个 scheme 均 skipped="NO"
- 未自证：无
- commit：未提交（等合并）
```

字段口径：

| 字段 | 含义 |
|---|---|
| 级别 | `L1` 文本 / 规则类直改；`L2` 代码类经 QuickCoder |
| 文件 | 改了哪几个文件，`+a/-b` 行数 |
| 验证 | 证据三行摘要（编译 / lint / 测试）或 L1 的复核方式 |
| 未自证 | 视觉 / 交互 / 真机点按等移交项；无则写「无」 |
| commit | 是否已提交；未提交写「等合并」 |

## 数据统计（迭代用）

### metrics.tsv — 需求质量台账

归档第 7 步由 reviewer 追加一行（一个需求一行，不覆盖）。只填脚本取不到的质量数据：

| 列 | 含义 |
|---|---|
| `date` | 归档日期 YYYY-MM-DD |
| `req` | `{模块名}/{功能名}` |
| `type` | `feature` / `refactor` / `bug` / `ui` / `chore` |
| `channel` | `direct` / `plan` |
| `ann_self` / `ann_report` / `ann_adopt` / `ann_miss` | annotater 台账：自采纳 / 上报裁决 / 采纳 / 漏报回灌（否决 + 跳过 = 上报 - 采纳） |
| `review` | `轮次/打回主因`（主因：`plan` / `coder` / `criteria` / `-`） |
| `quality` | `P0/P1/P2` |
| `plan_gap` | 下游发现的 plan 级缺口数 |
| `rework` | coder 返工 Step 数 |
| `notes` | 一句备注（异常 / 特例） |

- 子代理调用数 / tokens / 耗时用 `Scripts/stats_sessions.py` 取；门禁拦截看 `.opencode/gate.log`；**不重复手记**。
- 列固定，新增列须先删一列（目标 ≤13 列），否则无法跨需求聚合。

### 自动数据源

- `./Scripts/stats_sessions.py [--since YYYY-MM-DD] [--dir .] [--json]`：按任务聚合子代理调用数 / tokens / 耗时（墙钟跨度）/ 模型分布，只读会话元数据。
- `.opencode/gate.log`：`check_handoff.sh` 每次调用的 TSV 记录（时间 / plan / 角色 / 结果 / 状态 / 轮次 / 版本 / 原因），用于统计门禁拦截分布。

## 核心规则速查

- **一个需求一个文件夹**：调研、计划、review 同处 `work/active/{模块名}/{功能名}/`，扩展需求在文件夹内升版本
- **单测随实现**：planner 定义测试环境与用例清单，coder 每 Step 补 / 更新单测并跑 `xcodebuild test`，reviewer 只执行并抽查（写法遵循 `testing-standards` skill）
- **状态值**：只用 `规划中 / 实施中 / review 中 / review 打回 / 已完成 / 已废弃`；P2 写备注，不写 `已完成（P2 遗留）`
- **review 上限**：同一需求 review 满 3 轮仍未签收 → 主 Agent 停止自动往返，交用户裁决；轮次口径为「一次 reviewer 调用并产出 review 文档 = 1 轮」，计数写入 review 头部
- **直通道留痕**：每次直通道交付在 `work/changelog/YYYY-MM.md` 追加一条，未留痕视为未交付

## tmp/ — 临时文件目录

项目根 `tmp/` 是临时文件落点（截图、图片素材等），`init.sh` 已在 `.gitignore` 配置忽略：

- **与 `work/` 无关**：`work/` 是结构化文档目录（进 git），`tmp/` 是临时区（不进 git）
- 需要给 agent 提供截图 / 素材时丢进 `tmp/`，agent 会在项目根与 `tmp/` 查找
- 用时再建，不预创建；有价值的结论不留在 `tmp/`——沉淀进 `work/` 对应需求文件夹或 `MEMORY.md`
