# opencode-config

团队共享的 OpenCode 配置，面向 Swift / iOS 项目，包含自定义 Agent、Skill、模板和工作流。

## 快速初始化

### 新项目

```bash
# 方式一：在目标项目根目录下远程一行搞定
curl -sL https://raw.githubusercontent.com/ze230123/opencode-config/main/init.sh | bash -s /path/to/project

# 方式二：本地脚本（可指定路径，默认为当前目录）
./init.sh /path/to/new-project
```

### 更新已有项目配置

```bash
git pull
./init.sh /path/to/project
```

## 配置内容

| 目录/文件 | 说明 |
|----------|------|
| `workflow.md` | 工作流约束（核心原则、协作流程、职责边界、上下文管理） |
| `agents/` | 自定义 Agent（planner, annotater, coder, reviewer, image-reader） |
| `skills/` | Skill 定义（coding-standards, naming-conventions, os-logger, urouter, network） |
| `work/template/` | 模板（Swift Feature / Swift Refactor 计划、Research 调研、功能收尾 Review、代码审查） |
| `work/README.md` | 工作目录 + `tmp/` 临时目录约定说明 |
| `agents-guide.md` | Agent 使用说明 |

## 初始化自动配置

`init.sh` 会自动完成以下配置：

- 复制 `workflow.md` 到项目 `.opencode/workflow.md`（工作流约束）
- 复制 Agent、Skill 到项目 `.opencode/` 目录；复制模板到项目 `work/template/`，复制工作目录说明到 `work/README.md`
- 幂等配置目标项目 `.gitignore`：追加 `tmp/`（临时文件目录，截图/素材落点）
- 自动清理目标项目中旧版的 `plans/template/`、`reviews/template/`（模板已并入 `work/template/`；`plans/`、`reviews/` 下的历史文档保留，需手动迁移到 `work/active/{模块名}/{功能名}/`）
- 交互式为 `image-reader` 选择视觉模型（从全局配置读取，标注支持视觉的模型，注入 frontmatter；`--all-skills` 跳过）
- 配置 `opencode.json`：添加 `.opencode/workflow.md` 和 `PROFILE.md` 到 instructions，添加 Xcode MCP
- 交互式生成 `PROFILE.md`

`workflow.md` 与 `AGENTS.md` 各司其职：
- **`.opencode/workflow.md`** — 团队通用的工作流约束（init.sh 复制，Agent 必须遵守）
- **`AGENTS.md`** — 项目特定上下文（由 `opencode /init` 生成，描述项目架构和约定）

两者互不干扰：先运行 `init.sh` 复制工作流约束，再运行 `opencode /init` 生成项目上下文。

## 更新配置

修改此仓库后，团队成员 pull 并重新运行 `init.sh` 即可同步。再次安装时会自动清理源中已不存在的旧文件（如 agent 改名后旧文件会被删除）。

项目级自定义配置：直接修改项目内对应文件，init.sh 不会覆盖已存在的文件。

## PROFILE.md

初始化时会交互式询问名字和称呼，自动生成项目根目录的 `PROFILE.md`。已有 PROFILE.md 则跳过，不会覆盖。
