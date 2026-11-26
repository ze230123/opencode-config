# AGENTS.md

本仓库是团队共享的 OpenCode 配置仓库，面向 Swift / iOS 项目。自身**不含 Swift 代码、构建系统或测试套件**——内容是 Markdown 文档 + 一个 bash 安装脚本，通过 `init.sh` 分发到目标项目。

## 仓库性质

- 不是应用项目：没有 `Package.swift` / `package.json` / 测试 / lint 配置。不要找构建或测试命令。
- 分发机制：`init.sh` 把本仓库内容复制到目标项目的 `.opencode/`、`work/template/`，并改写目标项目的 `opencode.json`。
- 验证改动：本地跑 `bash init.sh /tmp/test-target` 检查产物；跑 `bash scripts/verify-structure.sh` 做静态检查。没有自动化测试。

## init.sh 分发契约

修改本仓库时必须遵守——这是判断“改了某文件后用户会不会拿到”的唯一依据：

| 源 | 目标 | 覆盖策略 |
|----|------|---------|
| `workflow.md` | `.opencode/workflow.md` | 总是覆盖 |
| `agents/*.md` | `.opencode/agents/*.md` | 总是覆盖；目标中源已删除的旧文件会被清理 |
| `agents-guide.md` | `.opencode/agents-guide.md` | 总是覆盖 |
| `skills/<name>/SKILL.md` | `.opencode/skills/<name>/SKILL.md` | 安装时可选择；选中的覆盖，未选中的保留；源已删除的目录会被清理 |
| `work/template/*.md` | `work/template/*.md` | 总是覆盖；源已删除的旧模板会被清理；同时自动清理目标中旧版 `plans/template/`、`reviews/template/`（`plans/`、`reviews/` 下的历史文档保留，提示用户手动迁移） |
| `work/README.md` | `work/README.md` | 总是覆盖（工作目录 + `tmp/` 约定的人读说明） |
| 目标 `.gitignore` | 目标项目根 | 幂等追加 `tmp/`（已存在则不动），不删除任何内容 |
| `PROFILE.md` | 目标项目根 | **仅当不存在时创建，永不覆盖** |
| `opencode.json` | 目标项目根 | 合并：仅追加缺失的 instructions 项与 xcode MCP，不删除任何内容 |

非显而易见的点：

- **Skill 每个目录只分发 `SKILL.md` 一个文件**——`init.sh` 硬编码只 copy `SKILL.md`。在 skill 目录里加其他文件不会分发到目标项目。
- **改 skill/agent 名 = 删旧建新**：`init.sh` 会自动清理目标里源已不存在的旧文件，目标项目内对旧文件的本地修改会丢失。
- **`work/` 只分发 `template/` 和 `README.md`**：目标项目运行时的 `work/active/{模块名}/{功能名}/`（进行中）与 `work/archive/`（已归档）由 agent 按需创建，`init.sh` 不创建也不清理这两个状态目录。归档规则：签收归档只留最终执行的 plan；已废弃归档全量保留。`tmp/`（临时文件目录）由 agent/用户按需创建，`init.sh` 只负责在目标 `.gitignore` 写入忽略规则，不创建目录。
- 远程安装（curl）也走同一个 `init.sh`（临时克隆后执行），逻辑一致。
- **image-reader.md 的 `model` 字段由 `init.sh` 交互注入**：`agents/*.md` 复制后，`init.sh` 从全局配置 `~/.config/opencode/opencode.json` 读取模型列表（`provider.*.models` + 顶层 `model`/`small_model`），交互让用户选择并按 `modalities.input` 是否含 `image` 标注 `[视觉]`，把 `model:` 注入目标项目 `image-reader.md` frontmatter（幂等，已有则替换）。`--all-skills` 非交互模式跳过，继承 primary。源仓库 `agents/image-reader.md` 不含 `model` 字段。

## 目录职责

| 路径 | 角色 | 是否分发 |
|------|------|---------|
| `agents/` | 子代理定义（planner / annotater / coder / reviewer） | 是 |
| `skills/` | Skill 定义，每目录一个 `SKILL.md` | 是 |
| `work/template/` | 模板（Swift Feature / Swift Refactor 计划、Research 调研、功能收尾 Review、代码审查） | 是 |
| `work/README.md` | 工作目录 + `tmp/` 约定说明（分发到目标项目 `work/README.md`） | 是 |
| `workflow.md` | 工作流约束，经 `opencode.json` instructions 注入所有 agent | 是 |
| `agents-guide.md` | Agent 使用说明 | 是 |
| `dev-workflow.md` | 方法论文档（ASCII 流程图、方法论详解） | **否，仅本仓库参考** |
| `init.sh` | 安装脚本 | 自身 |
| `PROFILE.example.md` | PROFILE 示例 | 否 |

## 修改约定

- **不要“纠正” `annotater` 拼写**——这是刻意命名（见 git log 的 rename 记录），agent 文件、触发规则、文档全部引用此名。改了会全链路断裂。
- **agent frontmatter**：`description`（含 `USE FOR` / `DO NOT USE FOR`）、`mode: subagent`、可选 `permission`（如 annotater `bash: deny`）。
- **skill frontmatter**：`name`、`description`（含 `USE FOR` / `DO NOT USE FOR`）、`license`、`metadata.author/version`。
- 内容与回复均用中文，专有名词保持英文——与现有文档一致。
- 修改 agent / workflow 时，必须保持 **plan → annotate → code → review** 的阶段分离与 plan 状态机（主线 `规划中 → 实施中 → review 中 → 已完成`；`review 中` 经 `review 打回` 回退修复后重新 review）一致。详见 `workflow.md`、`dev-workflow.md`。
- 本仓库的 `AGENTS.md` 描述仓库自身；目标项目里的 `AGENTS.md` 由 `opencode /init` 生成、描述该项目，两者无关，不要在本仓库替目标项目写项目级上下文。

## 提交约定

提交信息用 conventional 前缀（`feat:` / `fix:` / `refactor:` / `docs:` / `refine:`），正文可中英混合，参考近期 git log。

## Skill 验证

Skill 验证遵循 `skill-verification.md` 中定义的 6 层体系（静态结构 → Discovery → Trigger → Behavior → Negative → Regression）。

- 测试用例存放于 `skills/<name>/tests/`，仅仓库内使用，`init.sh` 不分发
- 静态结构检查：`bash scripts/verify-structure.sh`
- 修改 Skill 后必须更新对应测试用例并执行回归测试
