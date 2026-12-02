# AGENTS.md

本仓库是团队共享的 OpenCode 配置仓库，面向 OpenCode V2 + Swift / iOS 项目。自身**不含 Swift 代码、构建系统或测试套件**——内容是 Markdown 文档 + 一个 bash 安装脚本，通过 `init.sh` 分发到目标项目。

## 仓库性质

- 不是应用项目：没有 `Package.swift` / `package.json` / 测试 / lint 配置。不要找构建或测试命令。
- 分发机制：`init.sh` 把本仓库内容复制到目标项目的 `.opencode/`、`work/template/`，并改写目标项目的 `opencode.json(c)`。
- 验证改动：本地跑 `bash init.sh --all-skills /tmp/test-target` 检查产物（会自动创建 PROFILE.md / MEMORY.md，不交互）；跑 `bash scripts/verify-structure.sh` 做静态检查（会拦截缺失测试、悬空 skill 引用、伪状态等）。没有自动化测试套件。

## init.sh 分发契约

修改本仓库时必须遵守——这是判断“改了某文件后用户会不会拿到”的唯一依据：

| 源 | 目标 | 覆盖策略 |
|----|------|---------|
| `workflow.md` | `.opencode/workflow.md` | 总是覆盖 |
| `agents/*.md` | `.opencode/agents/*.md` | 总是覆盖；源中已删除的旧文件按 manifest 清理，项目自定义 agent 保留 |
| `agents-guide.md` | `.opencode/agents-guide.md` | 总是覆盖 |
| `skills/<name>/`（`.md`） | `.opencode/skills/<name>/` | 安装时可选择；选中的覆盖，未选中的保留；`coding-standards` / `comment-standards` / `naming-conventions` / `testing-standards` 强制安装；分发目录下除 `tests/` 外的全部文件（含 `references/`）；源已删除的文件按 manifest 清理，项目自定义 skill 保留 |
| `work/template/*.md` | `work/template/*.md` | 总是覆盖；源已删除的旧模板按 manifest 清理，项目自定义模板保留；同时自动清理目标中旧版 `plans/template/`、`reviews/template/`（`plans/`、`reviews/` 下的历史文档保留，提示用户手动迁移） |
| `work/README.md` | `work/README.md` | 总是覆盖（目录结构、命名/版本、归档、`tmp/` 约定的人读说明） |
| 目标 `.gitignore` | 目标项目根 | 幂等追加 `tmp/`、`PROFILE.md`、`opencode.json*.bak`（已存在则不动），不删除任何内容 |
| `PROFILE.md` | 目标项目根 | **仅当不存在时创建，永不覆盖；个人文件，写入目标 `.gitignore`** |
| `MEMORY.example.md` | 目标项目根 `MEMORY.md` | **仅当不存在时创建，永不覆盖；团队共享，建议进 git** |
| `opencode.json(c)` | 目标项目根（或 `.opencode/` 下已存在的配置） | 合并：追加缺失的 instructions 项、`mcp.servers.xcode`；支持 JSONC，改写前备份 `.bak`，解析失败直接报错退出 |
| 分发清单 | `.opencode/.opencode-config-manifest` | 记录本次分发的文件，供下次安全清理；不记录项目自定义文件 |

非显而易见的点：

- **Skill 分发除 `tests/` 外的整个目录**——`SKILL.md` 是入口，`references/*.md` 按需读取；`tests/` 仅仓库内使用，不分发。新增 skill 文件无需改白名单。
- **改 skill/agent 名 = 删旧建新（按 manifest）**：`init.sh` 依据 `.opencode/.opencode-config-manifest` 清理源中已不存在的旧文件；不在 manifest 里的项目自定义文件保留。首次用新版 `init.sh` 覆盖旧安装时没有历史 manifest，旧文件可能残留，需手动确认一次。
- **`work/` 只分发 `template/` 和 `README.md`**：目标项目运行时的 `work/active/{模块名}/{功能名}/`（进行中）与 `work/archive/`（已归档）由 agent 按需创建，`init.sh` 不创建也不清理这两个状态目录。归档规则：签收归档保留最终 plan + 最终 review + research；已废弃归档全量保留。`tmp/`（临时文件目录）由 agent/用户按需创建，`init.sh` 只负责在目标 `.gitignore` 写入忽略规则，不创建目录。
- 远程安装（curl）也走同一个 `init.sh`（临时克隆后执行），逻辑一致。
- **`--all-skills` / 无 tty 是非交互模式**：安装全部 skill，跳过 image-reader 模型提问（目标已有 `model` 则保留），生成“开发者”占位 `PROFILE.md`；不会因 `/dev/tty` 不存在而中断，也不会留下半安装。
- **image-reader.md 的 `model` 字段由 `init.sh` 交互注入**：`agents/*.md` 复制后，`init.sh` 从全局配置 `~/.config/opencode/opencode.json(c)` 读取模型列表（V2 `providers.*.models` + `capabilities.input`，兼容 V1 `provider.*.models` + `modalities.input`），交互让用户选择并标注 `[视觉]`，把 `model:` 注入目标项目 `image-reader.md` frontmatter（幂等，已有则替换）。非交互模式不询问：目标原有 `model` 会保留（避免整文件覆盖丢失视觉模型），没有则跳过、继承 primary。源仓库 `agents/image-reader.md` 不含 `model` 字段。
- **PROFILE.md 是个人文件**：`init.sh` 会生成并加入目标 `.gitignore`，不随团队共享；`MEMORY.md` 相反，是团队经验库，首次从 `MEMORY.example.md` 生成，建议进 git。

## 目录职责

| 路径 | 角色 | 是否分发 |
|------|------|---------|
| `agents/` | 子代理定义（planner / annotater / coder / reviewer / image-reader） | 是 |
| `skills/` | Skill 定义，每目录一个 `SKILL.md`；大 skill 的细节在 `references/`，按需读取 | 是（`tests/` 除外） |
| `work/template/` | 模板（Swift Feature / Swift Refactor 计划、Research 调研、功能收尾 Review、代码审查、测试报告） | 是 |
| `work/README.md` | 工作目录、命名/版本、归档 + `tmp/` 约定说明（分发到目标项目 `work/README.md`） | 是 |
| `scripts/check_handoff.sh` | 流程门禁脚本（plan 交接校验 + release 放行升版，分发到目标项目 `Scripts/`） | 是 |
| `friction-log.md` | 规则摩擦日志模板（首装创建目标 `.opencode/friction-log.md`，更新不覆盖运行数据，不进 manifest） | 是（仅当不存在） |
| `workflow.md` | 工作流约束，经 `opencode.json(c)` instructions 注入所有 agent | 是 |
| `agents-guide.md` | Agent 使用说明 | 是 |
| `dev-workflow.md` | 方法论文档（ASCII 流程图、方法论详解） | **否，仅本仓库参考** |
| `init.sh` | 安装脚本 | 自身 |
| `MEMORY.example.md` | 团队经验库示例（首次安装生成项目根 `MEMORY.md`） | 是（仅当目标不存在） |
| `PROFILE.example.md` | PROFILE 示例 | 否 |

## 修改约定

- **不要“纠正” `annotater` 拼写**——这是刻意命名（见 git log 的 rename 记录），agent 文件、触发规则、文档全部引用此名。改了会全链路断裂。
- **agent frontmatter（V2）**：`description`（含 `USE FOR` / `DO NOT USE FOR`）、`mode: subagent`、可选 `permissions` 列表（如 annotater / image-reader `{ action: shell, resource: "*", effect: deny }`）。不要用 V1 的 `permission` / `bash: deny` 写法。
- **skill frontmatter**：`name`、`description`（含 `USE FOR` / `DO NOT USE FOR`）、`license`、`metadata.author/version`、`metadata.scope`（`core` = 每个 plan 必须声明 / `domain` = 按需；缺省按 `domain`）。
- **OpenCode 配置字段（V2）**：`providers`（不是 `provider`）、`mcp.servers`（不是顶层 `mcp.<name>`）、`capabilities.input`（不是 `modalities.input`）、`permissions`（不是 `permission`）。`init.sh` 对旧字段做兼容读取/迁移，但新代码只写 V2。
- 内容与回复均用中文，专有名词保持英文——与现有文档一致。
- 修改 agent / workflow 时，必须保持 **plan → annotate → code → review** 的阶段分离与 plan 状态机（主线 `规划中 → 实施中（release 脚本放行成功）→ review 中 → 已完成`；`review 中` 经 `review 打回` 回退修复后重新 review；任一阶段可转 `已废弃`，全量归档）一致。**闭环交接必须保留**：release 放行（`check_handoff.sh` 校验 + 升版）产出最新 plan 路径；「执行」只用于脚本放行、不直接调 coder；coder 完成把状态改 `review 中` 并交主 Agent 立即调 reviewer；reviewer 打回后主 Agent 立即调 coder；修复后再 review；P1 转后续 plan 必须先创建并记录路径。详见 `workflow.md`、`dev-workflow.md`。
- **测试责任不可倒挂**：planner 在 plan 定义测试环境与用例清单，coder 随实现写单测，reviewer 只执行测试与抽查覆盖、不代写测试代码；缺失/凑数用例记 P1。改动 agent / workflow 时同步维护 `workflow.md`、`work/template/` 与 `scripts/verify-structure.sh` 的对应检查。
- **上下文预算**：`workflow.md` 常驻注入，目标 ≤3k tokens；阶段细节放 agent / 模板，长 API 手册放 skill 的 `references/`。新增规则先判断它属于「常驻 / 阶段 / 按需」哪一层，不要把阶段规则继续堆进 workflow。
- 本仓库的 `AGENTS.md` 描述仓库自身；目标项目里的 `AGENTS.md` 由 `opencode /init` 生成、描述该项目，两者无关，不要在本仓库替目标项目写项目级上下文。

## 提交约定

提交信息用 conventional 前缀（`feat:` / `fix:` / `refactor:` / `docs:` / `refine:`），正文可中英混合，参考近期 git log。

## Skill 验证

Skill 验证遵循 `skill-verification.md` 中定义的 6 层体系（静态结构 → Discovery → Trigger → Behavior → Negative → Regression）。其中只有第 1 层（结构）与代码块语法/类型检查是自动化的：`bash scripts/verify-structure.sh`；Trigger / Behavior / Negative / Regression 仍需按 `skill-verification.md` 在对话中执行。修改 skill 示例后必须跑代码块检查（`swiftc` 可捕获语法与类型错误）。

- 测试用例存放于 `skills/<name>/tests/`，仅仓库内使用，`init.sh` 不分发
- 静态结构检查：`bash scripts/verify-structure.sh`
- 修改 Skill 后必须更新对应测试用例并执行回归测试
