# opencode-config

团队共享的 OpenCode 配置，面向 Swift / iOS 项目，包含自定义 Agent、Skill、模板和工作流。

> 基于 **OpenCode V2**（`permissions` 列表、`providers`、`mcp.servers`、`capabilities.input`）。V1 配置仍可读取，但本仓库只按 V2 维护。

## 快速初始化

### 新项目

```bash
# 方式一：在目标项目根目录下远程一行搞定
curl -sL https://raw.githubusercontent.com/ze230123/opencode-config/main/init.sh | bash -s /path/to/project

# 方式二：本地脚本（可指定路径，默认为当前目录）
./init.sh /path/to/new-project

# 方式三：CI / 非交互（安装全部 skill，跳过所有提问）
./init.sh --all-skills /path/to/project
```

### 更新已有项目配置

```bash
git pull
./init.sh /path/to/project
```

## 配置内容

| 目录/文件 | 说明 |
|----------|------|
| `workflow.md` | 工作流约束（核心原则、协作流程、职责边界、上下文管理、证据规则） |
| `agents/` | 自定义 Agent（planner, annotater, coder, quick-coder, reviewer） |
| `commands/` | 自定义命令（`/audit-agents`：Agent 体系只读体检） |
| `skills/` | Skill 定义（coding-standards, comment-standards, naming-conventions, testing-standards, os-logger, urouter, network, ubase）；大 skill 的细节在 `references/`，按需读取 |
| `work/template/` | 模板（Swift Feature / Swift Refactor 计划、Research 调研、功能收尾 Review、代码审查、测试报告） |
| `work/README.md` | 工作目录、命名/版本、归档与 `tmp/` 临时目录约定说明 |
| `MEMORY.example.md` | 团队经验库示例（首次安装生成项目根 `MEMORY.md`） |
| `agents-guide.md` | Agent 使用说明 |
| `scripts/check_handoff.sh` | 流程门禁脚本（plan 交接校验 + release 放行升版，安装到目标项目 `Scripts/`） |
| `scripts/stats_sessions.py` | 会话数据统计（按任务聚合子代理调用数 / tokens / 耗时，安装到目标项目 `Scripts/`） |
| `friction-log.md` | 规则摩擦日志模板（首装创建 `.opencode/friction-log.md`，更新不覆盖运行数据） |

## 初始化自动配置

`init.sh` 会自动完成以下配置：

- 复制 `workflow.md` 到项目 `.opencode/workflow.md`（工作流约束）
- 复制 Agent、Skill、Command 到项目 `.opencode/` 目录；skill 目录下除 `tests/` 外的全部文件都会分发（含 `references/`）；复制模板到项目 `work/template/`，复制工作目录说明到 `work/README.md`
- 基础规范 skill（`metadata.scope: core`）强制安装：plan 只声明本次需要的 skill，但 core 是每条实施的底线，避免 planner 声明后 coder 加载不到
- 幂等配置目标项目 `.gitignore`：追加 `tmp/`（临时文件）、`PROFILE.md`（个人配置，不共享）、`opencode.json*.bak`（配置备份）、`.opencode/gate.log`（门禁调用日志，运行时数据）
- 自动清理目标项目中旧版的 `plans/template/`、`reviews/template/`（模板已并入 `work/template/`；`plans/`、`reviews/` 下的历史文档保留，需手动迁移到 `work/active/{模块名}/{功能名}/`）
- 配置 `opencode.json(c)`（V2）：写入 `.opencode/workflow.md` 和 `PROFILE.md` 到 `instructions`，并在 `mcp.servers.xcode` 添加 Xcode MCP；支持 JSONC，改写前备份为 `.bak`（改写后的文件是标准 JSON，原注释只保留在备份里），解析失败直接报错退出
- 生成 `PROFILE.md`（个人配置）与 `MEMORY.md`（团队经验库，仅当不存在时创建）
- 用 `.opencode/.opencode-config-manifest` 记录已分发文件：源中删除的旧文件会被清理，项目自己新增的 agent / skill / template 不会被误删
- 分发 `Scripts/stats_sessions.py`（会话统计）；首次创建 `work/metrics.tsv`（需求质量台账，运行数据，更新不覆盖）；门禁调用记录由 `check_handoff.sh` 写入 `.opencode/gate.log`
- 安装结束提示子代理固定模型依赖（planner / reviewer → `tokenhub/glm-5.4#high`，annotater / coder / quick-coder → `tokenhub/deepseek/deepseek-flash#high`），并校验全局配置 `providers.tokenhub.models` 是否含对应模型；缺失只告警不阻断，补齐后子代理方可启动
- `--all-skills` 或无可用终端时自动进入非交互模式，不会卡在 `PROFILE.md` 提问

`workflow.md` 与 `AGENTS.md` 各司其职：
- **`.opencode/workflow.md`** — 团队通用的工作流约束（init.sh 复制，Agent 必须遵守）
- **`AGENTS.md`** — 项目特定上下文（由 `opencode /init` 生成，描述项目架构和约定）

两者互不干扰：先运行 `init.sh` 复制工作流约束，再运行 `opencode /init` 生成项目上下文。

## 更新配置

修改此仓库后，团队成员 pull 并重新运行 `init.sh` 即可同步。再次安装会覆盖源仓库分发的文件，并按 `.opencode/.opencode-config-manifest` 清理源中已删除的旧文件；**项目自己新增的 agent / skill / template 不在 manifest 中，会被保留**。

覆盖策略：

| 目标 | 再次安装时 |
|------|-----------|
| `.opencode/workflow.md`、`.opencode/agents/*.md`、`.opencode/agents-guide.md`、`.opencode/commands/*.md` | 总是覆盖 |
| `.opencode/skills/<name>/SKILL.md` | 选中的覆盖，未选中的保留 |
| `work/template/*.md`、`work/README.md` | 总是覆盖 |
| `PROFILE.md`、`MEMORY.md` | 仅当不存在时创建，永不覆盖 |
| `opencode.json(c)` | 合并 `instructions` 与 `mcp.servers.xcode`，不删除其他配置 |
| `.gitignore` | 幂等追加 `tmp/`、`PROFILE.md`、`opencode.json*.bak` |

> 想保留本地修改：不要直接改分发文件，改到项目自定义文件里；或先提交到本仓库再走 `init.sh` 同步。

## 仓库自检

```bash
bash scripts/verify-structure.sh   # 结构 + 跨文件引用 + 上下文预算/归档策略 + 代码块检查
bash scripts/check-snippets.sh     # 单独检查 SKILL.md / references 中的 Swift 代码块
```

`check-snippets.sh` 用 `swiftc` 对代码块做语法检查；标记 `<!-- snippet: typecheck -->` 的块会做类型检查，`<!-- snippet: skip -->` 的块（伪代码/片段）跳过。修改 skill 示例后必须两边都跑。

## PROFILE.md

初始化时会交互式询问名字和称呼，自动生成项目根目录的 `PROFILE.md`。已有 PROFILE.md 则跳过，不会覆盖。

`PROFILE.md` 是**个人文件**（名字、称呼、个人偏好），`init.sh` 会把它写入目标项目的 `.gitignore`，不随团队共享。如果它已经被 git 跟踪，请执行：

```bash
git rm --cached PROFILE.md
```

非交互安装（`--all-skills` 或无 tty）会生成“开发者”占位内容，后续手动改成自己的名字/称呼即可。

## MEMORY.md

`MEMORY.md` 是**团队共享**的经验库，`init.sh` 首次安装时从 `MEMORY.example.md` 生成一次，之后永不覆盖，建议提交到 git。格式为“顶部索引 + 按日期/模块的条目”，由 reviewer 签收归档时和主 Agent 直通道排障后写入。
