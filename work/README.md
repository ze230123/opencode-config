# work/ — 工作目录说明

> 面向人的导读。机器约束以 `.opencode/workflow.md` 第八节（目录结构）、第九节（命名规范）为准，本文档与之不一致时以 workflow 为准并修正本文档。

## 目录结构

```
work/
├── active/                  # 进行中（未归档）
│   └── {模块名}/{功能名}/    # 一个需求一个文件夹
│       ├── research.md              # 调研（唯一，无版本号）
│       ├── plan-v{主.次.修订}.md    # 计划（升版产生新文件）
│       ├── review-v{主.次.修订}.md  # 功能收尾（必须）
│       ├── code-review-v{主.次.修订}.md  # 代码审查（按需）
│       └── test-report-v{主.次.修订}.md  # 独立测试报告（按需）
├── archive/                 # 已归档
│   └── {模块名}/{功能名}/plan-v{主.次.修订}.md  # 只保留最终执行的 plan
└── template/                # 模板（源模板覆盖更新；项目自定义模板保留）
```

项目根还有两个与工作流直接相关的文件：

| 文件 | 归属 | 说明 |
|------|------|------|
| `MEMORY.md` | 团队共享（进 git） | 经验库；按 `MEMORY.example.md` 格式维护，顶部索引 + 按需 grep |
| `PROFILE.md` | 个人（init.sh 写入 `.gitignore`） | 名字/称呼/个人偏好；不随团队共享 |

## 核心规则速查

- **一个需求一个文件夹**：调研、计划、review 同处 `work/active/{模块名}/{功能名}/`，扩展需求在文件夹内升版本，不新开文件夹
- **模块名** UpperCamelCase（与项目模块一致）；跨模块需求改动面 ≥2 个模块才用 `Common`，可归入单一模块的禁止用
- **功能名** kebab-case，如 `search-history`
- **版本号** `v{主.次.修订}`，初始 `v1.0.0`：主=推翻重写、次=需求变更、修订=修正；版本比较按语义逐段比较数值，禁止字典序
- **review / code-review** 与关联 plan 同目录、版本号一致；打回后 plan 升修订号，新 review 必须继承上一版未关闭的 P0/P1
- **单测随实现**：planner 在 plan 里探测测试 target、写明执行命令与用例清单，coder 每个 Step 实现后补/更新单测并跑 `xcodebuild test`（写法遵循 `testing-standards` skill），reviewer 只执行测试并抽查覆盖（缺失/凑数用例记 🟠 P1，不代写测试）；测试代码在项目测试 target，`test-report-*.md` 只是按需的独立报告
- **状态值**：plan 头部只用 `规划中 / 实施中 / review 中 / review 打回 / 已完成 / 已废弃`；P2 遗留写在备注，不写 `已完成（P2 遗留）`
- **P1 后续 plan**：需要转入新 plan 时，新建 `work/active/{模块名}/{功能名}-followup/`，路径记录在原 review 与 `MEMORY.md` 后才允许签收
- **归档**：签收后只保留最终执行的 plan 移入 `work/archive/`；已废弃的文件夹全量移入；归档前按 `MEMORY.example.md` 格式把经验与 research「结论与建议」（含备选方案否决理由）沉淀进 `MEMORY.md`

## tmp/ — 临时文件目录

项目根的 `tmp/` 是临时文件落点（截图、图片素材等），`init.sh` 已在 `.gitignore` 配置忽略：

- **与 `work/` 无关**：`work/` 是结构化文档目录（进 git），`tmp/` 是临时区（不进 git）
- 需要给 agent 提供截图/素材时丢进 `tmp/`，agent 会在项目根与 `tmp/` 查找
- 用时再建，不预创建；有价值的结论不留在 `tmp/`——沉淀进 `work/` 对应需求文件夹或 `MEMORY.md`
