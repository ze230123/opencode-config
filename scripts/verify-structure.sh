#!/bin/bash
# 第 1 层：静态结构验证
# 检查所有 SKILL.md、agent、work/template 模板的格式完整性
# 用法: bash scripts/verify-structure.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"
ERRORS=0
WARNINGS=0

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

pass()  { echo -e "  ${GREEN}PASS${NC} $1"; }
fail()  { echo -e "  ${RED}FAIL${NC} $1"; ERRORS=$((ERRORS+1)); }
warn()  { echo -e "  ${YELLOW}WARN${NC} $1"; WARNINGS=$((WARNINGS+1)); }

# ============================================================
# 1. Skill 结构检查
# ============================================================
echo ""
echo "=== 1. Skill 结构检查 ==="

for skill_dir in "${REPO_DIR}/skills/"*/; do
  [ -d "$skill_dir" ] || continue
  skill_name="$(basename "$skill_dir")"
  skill_file="${skill_dir}SKILL.md"

  echo ""
  echo "--- ${skill_name} ---"

  # 1.1 SKILL.md 存在
  if [ -f "$skill_file" ]; then
    pass "SKILL.md 存在"
  else
    fail "SKILL.md 不存在"
    continue
  fi

  # 1.2 frontmatter 存在
  if head -1 "$skill_file" | grep -q '^---$'; then
    pass "frontmatter 起始标记"
  else
    fail "frontmatter 起始标记缺失"
    continue
  fi

  # 提取 frontmatter
  FM=$(awk 'BEGIN{c=0} /^---$/{c++; if(c==2)exit; next} {print}' "$skill_file")

  # 1.3 name
  fm_name=$(echo "$FM" | grep '^name:' | sed 's/^name: *//')
  if [ -n "$fm_name" ]; then
    pass "name: ${fm_name}"
  else
    fail "name 缺失"
  fi

  # 1.4 name 格式（小写字母、数字、-）
  if echo "$fm_name" | grep -qE '^[a-z][a-z0-9-]*$'; then
    pass "name 格式正确 (${fm_name})"
  else
    fail "name 格式错误 (${fm_name})，须为小写字母、数字和 -"
  fi

  # 1.5 name 与目录名一致
  if [ "$fm_name" = "$skill_name" ]; then
    pass "name 与目录名一致"
  else
    fail "name (${fm_name}) 与目录名 (${skill_name}) 不一致"
  fi

  # 1.6 description
  fm_desc=$(echo "$FM" | grep '^description:' | sed 's/^description: *//')
  if [ -n "$fm_desc" ]; then
    pass "description 存在"
  else
    fail "description 缺失"
  fi

  # 1.7 description 含 USE FOR
  if echo "$fm_desc" | grep -q 'USE FOR'; then
    pass "description 含 USE FOR"
  else
    fail "description 缺少 USE FOR"
  fi

  # 1.8 description 含 DO NOT USE FOR
  if echo "$fm_desc" | grep -q 'DO NOT USE FOR'; then
    pass "description 含 DO NOT USE FOR"
  else
    fail "description 缺少 DO NOT USE FOR"
  fi

  # 1.9 license
  fm_license=$(echo "$FM" | grep '^license:' | sed 's/^license: *//')
  if [ -n "$fm_license" ]; then
    pass "license: ${fm_license}"
  else
    fail "license 缺失"
  fi

  # 1.10 metadata.author
  fm_author=$(echo "$FM" | grep 'author:' | sed 's/.*author: *//')
  if [ -n "$fm_author" ]; then
    pass "metadata.author: ${fm_author}"
  else
    fail "metadata.author 缺失"
  fi

  # 1.11 metadata.version
  fm_version=$(echo "$FM" | grep 'version:' | sed 's/.*version: *//')
  if [ -n "$fm_version" ]; then
    pass "metadata.version: ${fm_version}"
  else
    fail "metadata.version 缺失"
  fi

  # 1.11b metadata.scope（core = 每个 plan 必须，domain = 按需）
  fm_scope=$(echo "$FM" | grep 'scope:' | sed 's/.*scope: *//' | tr -d ' \r')
  case "$fm_scope" in
    core|domain) pass "metadata.scope: ${fm_scope}" ;;
    "") fail "metadata.scope 缺失（core / domain）" ;;
    *) fail "metadata.scope 非法 (${fm_scope})，须为 core 或 domain" ;;
  esac

  # 1.12 测试目录存在
  test_dir="${skill_dir}tests"
  if [ -d "${test_dir}/positive" ] && [ -d "${test_dir}/negative" ] && [ -d "${test_dir}/regression" ]; then
    pass "tests/ 目录结构完整"
  else
    warn "tests/ 目录结构不完整（需 positive/negative/regression）"
  fi

  # 1.13 测试用例数量
  pos_count=$(find "${test_dir}/positive" -name "*.md" ! -name ".gitkeep" 2>/dev/null | wc -l | tr -d ' ')
  neg_count=$(find "${test_dir}/negative" -name "*.md" ! -name ".gitkeep" 2>/dev/null | wc -l | tr -d ' ')
  if [ "$pos_count" -ge 3 ] 2>/dev/null; then
    pass "Positive 测试用例: ${pos_count} 个 (≥3)"
  else
    fail "Positive 测试用例: ${pos_count} 个 (至少 3 个)"
  fi
  if [ "$neg_count" -ge 3 ] 2>/dev/null; then
    pass "Negative 测试用例: ${neg_count} 个 (≥3)"
  else
    fail "Negative 测试用例: ${neg_count} 个 (至少 3 个)"
  fi
done

# ============================================================
# 2. Agent 文件检查
# ============================================================
echo ""
echo "=== 2. Agent 文件检查 ==="

for agent_file in "${REPO_DIR}/agents/"*.md; do
  [ -f "$agent_file" ] || continue
  agent_name="$(basename "$agent_file" .md)"

  echo ""
  echo "--- ${agent_name} ---"

  # 2.1 frontmatter 存在
  if head -1 "$agent_file" | grep -q '^---$'; then
    pass "frontmatter 起始标记"
  else
    fail "frontmatter 起始标记缺失"
    continue
  fi

  FM=$(awk 'BEGIN{c=0} /^---$/{c++; if(c==2)exit; next} {print}' "$agent_file")

  # 2.2 description
  fm_desc=$(echo "$FM" | grep '^description:' | sed 's/^description: *//')
  if [ -n "$fm_desc" ]; then
    pass "description 存在"
  else
    fail "description 缺失"
  fi

  # 2.3 description 含 USE FOR
  if echo "$fm_desc" | grep -q 'USE FOR'; then
    pass "description 含 USE FOR"
  else
    fail "description 缺少 USE FOR"
  fi

  # 2.4 description 含 DO NOT USE FOR
  if echo "$fm_desc" | grep -q 'DO NOT USE FOR'; then
    pass "description 含 DO NOT USE FOR"
  else
    fail "description 缺少 DO NOT USE FOR"
  fi

  # 2.5 mode: subagent
  if echo "$FM" | grep -q 'mode:.*subagent'; then
    pass "mode: subagent"
  else
    fail "mode 须为 subagent"
  fi

  # 2.6 annotater 特殊检查：V2 permissions 列表中的 shell deny
  if [ "$agent_name" = "annotater" ]; then
    if echo "$FM" | tr -d ' ' | grep -q 'action:shell' && echo "$FM" | tr -d ' ' | grep -q 'effect:deny'; then
      pass "annotater 权限: shell deny（V2 permissions）"
    else
      fail "annotater 须设置 V2 permissions 列表 action: shell + effect: deny"
    fi
  fi

  # 2.7 frontmatter 权限字段必须是 V2 permissions 列表
  if echo "$FM" | grep -q '^permission:'; then
    fail "仍在使用 V1 permission 字段，须改为 V2 permissions 列表"
  elif echo "$FM" | grep -q '^permissions:'; then
    if echo "$FM" | grep -q '^  - action:'; then
      pass "permissions 为 V2 规则列表"
    else
      fail "permissions 存在但不是 V2 规则列表（需 - action / resource / effect）"
    fi
  else
    pass "未声明 permissions（继承默认）"
  fi
done

# ============================================================
# 3. 模板检查（work/template）
# ============================================================
echo ""
echo "=== 3. 模板检查（work/template） ==="

for tmpl_file in "${REPO_DIR}/work/template/"*.md; do
  [ -f "$tmpl_file" ] || continue
  tmpl_name="$(basename "$tmpl_file")"

  echo ""
  echo "--- ${tmpl_name} ---"

  case "$tmpl_name" in
    plan_template_*)
      # 3.1 Skill 调用要求
      if grep -q 'Skill 调用要求' "$tmpl_file"; then
        pass "Skill 调用要求章节"
      else
        fail "缺少 Skill 调用要求章节"
      fi

      # 3.2 规划阶段自校验
      if grep -q '规划阶段自校验' "$tmpl_file"; then
        pass "规划阶段自校验"
      else
        warn "缺少规划阶段自校验"
      fi

      # 3.3 实施前检查清单
      if grep -q '实施前检查清单' "$tmpl_file"; then
        pass "实施前检查清单"
      else
        warn "缺少实施前检查清单"
      fi

      # 3.4 验证要点
      if grep -q '验证要点' "$tmpl_file"; then
        pass "验证要点章节"
      else
        fail "缺少验证要点章节"
      fi

      # 3.5 review 交接
      if grep -q 'Review 交接' "$tmpl_file"; then
        pass "Review 交接阶段"
      else
        warn "缺少 Review 交接阶段"
      fi

      # 3.6 测试方案
      if grep -q '测试方案' "$tmpl_file"; then
        pass "测试方案章节"
      else
        warn "缺少测试方案章节"
      fi

      # 3.6b 测试环境（测试 target / 命令 / 设备）
      if grep -q '测试环境' "$tmpl_file"; then
        pass "测试环境章节"
      else
        fail "缺少测试环境章节（target / 命令 / 设备）"
      fi

      # 3.6c Skill 清单不得写死具体 skill（规划时按需确定）
      if grep -qE '^\| `\.opencode/skills/[a-z0-9-]+/SKILL\.md`' "$tmpl_file"; then
        fail "Skill 调用要求写死了具体 skill，应由 planner 规划时枚举 .opencode/skills/ 后确定"
      else
        pass "Skill 清单未写死（规划时按需填写）"
      fi

      # 3.7 文件变更清单支持删除
      if grep -q '| 删除 |' "$tmpl_file"; then
        pass "文件变更清单含删除项"
      else
        warn "文件变更清单缺少删除项"
      fi

      # 3.6 禁止伪状态
      if grep -q '已完成（P2 遗留）' "$tmpl_file"; then
        fail "出现伪状态「已完成（P2 遗留）」，P2 应写入备注"
      else
        pass "未使用伪状态"
      fi
      ;;
    review_template.md)
      # 3.7 签收与归档
      for kw in "签收" "归档" "遗留问题" "上一版 Review" "后续 plan" "对应用例" "xcodebuild test"; do
        if grep -q "$kw" "$tmpl_file"; then
          pass "章节/字段: ${kw}"
        else
          warn "缺少章节/字段: ${kw}"
        fi
      done

      # 3.8 禁止伪状态
      if grep -q '已完成（P2 遗留）' "$tmpl_file"; then
        fail "review 模板出现伪状态「已完成（P2 遗留）」"
      else
        pass "未使用伪状态"
      fi
      ;;
    code_review_template.md)
      # 3.6 检查表存在
      check_count=$(grep -c '✅ / ❌ / N/A' "$tmpl_file" 2>/dev/null || true)
      if [ "$check_count" -ge 1 ] 2>/dev/null; then
        pass "检查表存在 (${check_count} 项)"
      else
        warn "未找到检查表 (✅ / ❌ / N/A)"
      fi

      # 3.7 必要章节
      for section in "命名规范检查" "项目结构检查" "编码规范检查" "注释规范检查"; do
        if grep -q "$section" "$tmpl_file"; then
          pass "章节: ${section}"
        else
          warn "缺少章节: ${section}"
        fi
      done
      ;;
    research_template.md)
      # 3.9 调研模板章节
      for section in "调研目标" "关键发现" "结论与建议" "风险与约束" "待确认问题"; do
        if grep -q "$section" "$tmpl_file"; then
          pass "章节: ${section}"
        else
          warn "缺少章节: ${section}"
        fi
      done
      ;;
    test_report_template.md)
      # 3.10 测试报告模板章节
      for section in "测试范围" "环境与命令" "用例与结果" "失败与阻塞" "结论"; do
        if grep -q "$section" "$tmpl_file"; then
          pass "章节: ${section}"
        else
          fail "缺少章节: ${section}"
        fi
      done
      ;;
    *)
      pass "未识别的模板类型，跳过专项检查"
      ;;
  esac
done

# ============================================================
# 4. 跨文件引用检查
# ============================================================
echo ""
echo "=== 4. 跨文件引用检查 ==="

REF_DIR="$(mktemp -d)"
trap 'rm -rf "$REF_DIR"' EXIT

# 4.1 agents / templates / workflow / agents-guide 中引用的 skill 必须存在
grep -rhoE '\.opencode/skills/[a-z0-9-]+/SKILL\.md' \
  "${REPO_DIR}/agents/"*.md \
  "${REPO_DIR}/work/template/"*.md \
  "${REPO_DIR}/workflow.md" \
  "${REPO_DIR}/agents-guide.md" 2>/dev/null \
  | sort -u > "${REF_DIR}/skills.txt"

if [ -s "${REF_DIR}/skills.txt" ]; then
  while IFS= read -r ref; do
    name="$(echo "$ref" | sed -E 's#.*/skills/([^/]+)/SKILL\.md#\1#')"
    if [ -f "${REPO_DIR}/skills/${name}/SKILL.md" ]; then
      pass "skill 引用存在: ${name}"
    else
      fail "引用了不存在的 skill: ${ref}"
    fi
  done < "${REF_DIR}/skills.txt"
else
  pass "未写死具体 skill 路径（由 planner 按 .opencode/skills/ 目录枚举）"
fi

# 4.2 引用的模板必须存在
grep -rhoE 'work/template/[A-Za-z0-9_.-]+\.md' \
  "${REPO_DIR}/agents/"*.md \
  "${REPO_DIR}/workflow.md" \
  "${REPO_DIR}/agents-guide.md" 2>/dev/null \
  | sort -u > "${REF_DIR}/templates.txt"

if [ -s "${REF_DIR}/templates.txt" ]; then
  while IFS= read -r ref; do
    if [ -f "${REPO_DIR}/${ref}" ]; then
      pass "模板引用存在: ${ref}"
    else
      fail "引用了不存在的模板: ${ref}"
    fi
  done < "${REF_DIR}/templates.txt"
else
  warn "未找到模板引用"
fi

# 4.3 README 不得再承诺「不会覆盖已存在的文件」
if grep -q '不会覆盖已存在的文件' "${REPO_DIR}/README.md"; then
  fail "README 仍包含与 init.sh 覆盖策略冲突的承诺"
else
  pass "README 覆盖策略与 init.sh 一致"
fi

# 4.4 init.sh 必须使用 V2 字段（模型列表解析已随 image-reader 下线移除，只校验 mcp.servers）
for kw in "servers"; do
  if grep -q "$kw" "${REPO_DIR}/init.sh"; then
    pass "init.sh 含 V2 关键字: ${kw}"
  else
    fail "init.sh 缺少 V2 关键字: ${kw}"
  fi
done

# ============================================================
# 5. 关键文件存在性
# ============================================================
echo ""
echo "=== 5. 关键文件存在性 ==="

for f in "workflow.md" "agents-guide.md" "AGENTS.md" "work/README.md" "README.md" "init.sh" "MEMORY.example.md" "PROFILE.example.md"; do
  if [ -f "${REPO_DIR}/${f}" ]; then
    pass "${f}"
  else
    fail "${f} 不存在"
  fi
done

# MEMORY.example.md 结构：顶部索引 + 条目
MEM_CONTENT="$(cat "${REPO_DIR}/MEMORY.example.md" 2>/dev/null || true)"
for kw in "索引" "条目" "现象" "根因" "解法" "已提炼到 skill"; do
  if echo "$MEM_CONTENT" | grep -q "$kw"; then
    pass "MEMORY.example.md 含 ${kw}"
  else
    fail "MEMORY.example.md 缺少 ${kw}"
  fi
done

# work/README.md 内容要点：work/ 结构与 tmp/ 约定
WR_CONTENT="$(cat "${REPO_DIR}/work/README.md" 2>/dev/null || true)"
if echo "$WR_CONTENT" | grep -q 'work/active'; then
  pass "work/README.md 含 active/ 结构说明"
else
  fail "work/README.md 缺少 work/active 结构说明"
fi
if echo "$WR_CONTENT" | grep -q 'tmp/'; then
  pass "work/README.md 含 tmp/ 约定"
else
  fail "work/README.md 缺少 tmp/ 约定"
fi

# ============================================================
# 6. 测试责任检查（planner 定义 / coder 编写 / reviewer 验收）
# ============================================================
echo ""
echo "=== 6. 测试责任检查 ==="

check_contains() {
  local file="$1" kw="$2" label="$3"
  if grep -q "$kw" "${REPO_DIR}/${file}" 2>/dev/null; then
    pass "$label"
  else
    fail "$label（${file} 缺少「${kw}」）"
  fi
}

check_contains "agents/planner.md" "测试环境" "planner 定义测试环境"
check_contains "agents/planner.md" "xcodebuild -list" "planner 探测测试 target"
check_contains "agents/coder.md" "单元测试" "coder 编写单元测试"
check_contains "agents/coder.md" "xcodebuild test" "coder 执行测试"
check_contains "agents/reviewer.md" "抽查" "reviewer 抽查用例覆盖"
check_contains "agents/reviewer.md" "不代写测试" "reviewer 不代写测试"
check_contains "workflow.md" "测试责任" "workflow 定义测试责任"
check_contains "work/template/plan_template_swift_feature.md" "测试环境" "feature 模板含测试环境"
check_contains "work/template/plan_template_swift_refactor.md" "测试环境" "refactor 模板含测试环境"
check_contains "work/template/review_template.md" "对应用例" "review 模板含用例覆盖判定"
check_contains "work/template/plan_template_swift_feature.md" ".opencode/skills/" "feature 模板含 skill 路径占位"
check_contains "work/template/plan_template_swift_refactor.md" ".opencode/skills/" "refactor 模板含 skill 路径占位"
check_contains "agents/planner.md" ".opencode/skills/" "planner 按目录枚举 skill"
check_contains "agents/planner.md" "metadata.scope" "planner 按 metadata.scope 判定必须性"
check_contains "work/template/plan_template_swift_feature.md" "metadata.scope" "feature 模板说明 scope 判定"
check_contains "work/template/plan_template_swift_refactor.md" "metadata.scope" "refactor 模板说明 scope 判定"
check_contains "init.sh" "SKILL_SCOPES" "init.sh 按 scope 强制安装 core"

# ============================================================
# 7. 需求澄清规则检查
# ============================================================
echo ""
echo "=== 7. 需求澄清规则检查 ==="

check_contains "workflow.md" "澄清结论卡" "workflow 定义澄清结论卡"
check_contains "workflow.md" "问题分流" "workflow 定义问题分流"
check_contains "workflow.md" "先取证再追问" "workflow 要求先取证再追问"
check_contains "workflow.md" "假设 + 风险 + 建议" "workflow 定义 2 轮后出口"
check_contains "workflow.md" "需求缺口回流" "workflow 定义需求缺口回流"
check_contains "workflow.md" "结论卡随任务下传" "workflow 要求结论卡随任务下传"
check_contains "agents/planner.md" "澄清结论卡" "planner 以澄清结论卡为需求背景来源"
check_contains "agents-guide.md" "澄清结论卡" "agents-guide 镜像澄清结论卡"

# ============================================================
# 8. 证据规则检查
# ============================================================
echo ""
echo "=== 8. 证据规则检查 ==="

check_contains "workflow.md" "证据规则" "workflow 定义证据规则"
check_contains "workflow.md" "禁止快照" "workflow 定义禁止快照"
check_contains "workflow.md" "门禁必须能失败" "workflow 定义门禁可失败"
check_contains "workflow.md" "⚠️ 未执行" "workflow 定义未执行降级标记"
check_contains "work/template/plan_template_swift_feature.md" "现状基线" "feature 模板含现状基线"
check_contains "work/template/plan_template_swift_refactor.md" "现状基线" "refactor 模板含现状基线"
check_contains "agents/planner.md" "基线采集" "planner 采集现状基线"
check_contains "agents/planner.md" "禁止快照" "planner 禁止快照"
check_contains "agents/reviewer.md" "门禁负向测试" "reviewer 做门禁负向测试"
check_contains "agents/reviewer.md" "未验证项必须关闭" "reviewer 关闭未验证项"

# ============================================================
# 9. 批次 2 规则检查
# ============================================================
echo ""
echo "=== 9. 批次 2 规则检查 ==="

check_contains "workflow.md" "git add -A work/" "workflow 归档后同步 git 索引"
check_contains "agents/reviewer.md" "「归档」七步顺序执行" "reviewer 归档细则收敛到 work/README"
check_contains "agents/reviewer.md" "纯改动任务" "reviewer 纯改动任务白名单判定"
check_contains "agents/planner.md" "体量预算" "planner 约束 plan 体量"
check_contains "agents/coder.md" "首步复测基线" "coder 首步复测基线"
check_contains "agents/annotater.md" "断言附证据" "annotater 断言附证据"
check_contains "agents-guide.md" "高频失效模式" "agents-guide 高频失效模式"

# ============================================================
# 10. 上下文预算与归档策略检查
# ============================================================
echo ""
echo "=== 10. 上下文预算与归档策略检查 ==="

check_contains "workflow.md" "三层上下文" "workflow 定义三层上下文分层"
check_contains "workflow.md" "review 满 3 轮" "workflow 定义 review 轮次上限"
check_contains "work/README.md" "保留最终 plan + 最终 review + 最终 code-review（有则保留）+ research" "work/README 归档保留审计证据"
check_contains "agents/reviewer.md" "归档后在输出摘要列出保留文件清单" "reviewer 归档结果写入摘要"
check_contains "skills/network/SKILL.md" "references/" "network skill 使用渐进披露"
check_contains "skills/os-logger/SKILL.md" "references/" "os-logger skill 使用渐进披露"
check_contains "skills/urouter/SKILL.md" "references/" "urouter skill 使用渐进披露"

# 通用 skill 不得写死具体项目值
if grep -qE 'com\.eagersoft|优志愿' "${REPO_DIR}/skills/"*/SKILL.md "${REPO_DIR}/skills/"*/references/*.md 2>/dev/null; then
  fail "skill 仍写死具体项目值（应移到 MEMORY.md「项目版值」）"
else
  pass "skill 未写死具体项目值"
fi

# SKILL.md 中引用的 references 文件必须存在
for skill_file in "${REPO_DIR}/skills/"*/SKILL.md; do
  [ -f "$skill_file" ] || continue
  skill_dir="$(dirname "$skill_file")"
  while IFS= read -r ref; do
    if [ -f "${skill_dir}/${ref}" ]; then
      pass "$(basename "$skill_dir") 引用存在: ${ref}"
    else
      fail "$(basename "$skill_dir") 引用了不存在的文件: ${ref}"
    fi
  done < <(grep -oE 'references/[A-Za-z0-9_.-]+\.md' "$skill_file" | sort -u)
done

# init.sh 分发 skill 目录下除 tests 外的全部文件
if grep -q 'find "${src}" -type f' "${REPO_DIR}/init.sh"; then
  pass "init.sh 分发 skill references"
else
  fail "init.sh 仍只复制 SKILL.md（references 不会分发）"
fi

# 会话统计脚本：语法可解析 + init 分发 + 文档登记
if python3 -c 'import ast,sys; ast.parse(open(sys.argv[1], encoding="utf-8").read())' "${REPO_DIR}/scripts/stats_sessions.py"; then
  pass "stats_sessions.py 语法检查通过"
else
  fail "stats_sessions.py 语法检查失败"
fi
check_contains "init.sh" "stats_sessions.py" "init 分发会话统计脚本"
check_contains "work/README.md" "metrics.tsv" "work/README 定义需求质量台账"
check_contains "workflow.md" "metrics.tsv" "workflow 指明 metrics 台账"
check_contains "init.sh" "子代理模型依赖" "init 提示子代理固定模型依赖"
check_contains "init.sh" "tokenhub/glm-5.4#high" "init 提示 planner/reviewer 模型"
check_contains "init.sh" "tokenhub/deepseek/deepseek-flash#high" "init 提示 annotater/coder 模型"
check_contains "work/metrics.tsv" "ann_adopt" "metrics 台账含采纳列"
check_contains "work/README.md" "ann_adopt" "work/README 与台账列一致"
check_contains "agents/reviewer.md" "metrics.tsv" "reviewer 归档写台账"

# ============================================================
# 11. Skill 代码块可编译性检查
# ============================================================
echo ""
echo "=== 11. Skill 代码块检查 ==="

SNIPPET_LOG="$(mktemp)"
if bash "${SCRIPT_DIR}/check-snippets.sh" > "$SNIPPET_LOG" 2>&1; then
  pass "Skill Swift 代码块语法/类型检查通过"
else
  fail "Skill Swift 代码块检查失败（详情见下方）"
  tail -30 "$SNIPPET_LOG"
fi
rm -f "$SNIPPET_LOG"

# ============================================================
# 12. 触发规则一致性检查
# ============================================================
echo ""
echo "=== 12. 触发规则一致性检查 ==="

check_contains "workflow.md" "不直接调 coder" "workflow 禁止「执行」直接调 coder"
if grep -q "image-reader" "${REPO_DIR}/workflow.md"; then
  fail "workflow 仍引用已下线的 image-reader"
else
  pass "workflow 已移除 image-reader"
fi
check_contains "agents/annotater.md" "版本号最高" "annotater 校验最新版本"
check_contains "agents/annotater.md" "本 agent 不做放行动作" "annotater 放行脚本化（release 归脚本）"
check_contains "agents/annotater.md" "check_handoff.sh" "annotater 引用 release 门禁脚本"
check_contains "agents/coder.md" "首次实施必须经 release 放行" "coder 区分首次实施与打回修复"
check_contains "agents/coder.md" "纯注释" "coder 纯改动任务禁用自动修复"
check_contains "agents/reviewer.md" "Review 轮次" "reviewer 记录 review 轮次"
check_contains "work/template/review_template.md" "Review 轮次" "review 模板记录 review 轮次"
check_contains "work/README.md" "轮次口径" "work README 定义 review 轮次口径"

# ============================================================
# 13. 直通道与留痕一致性检查
# ============================================================
echo ""
echo "=== 13. 直通道与留痕一致性检查 ==="

if [ -f "${REPO_DIR}/agents/fixer.md" ]; then
  fail "源仓残留 agents/fixer.md（已更名为 quick-coder）"
else
  pass "直通道子代理命名统一（quick-coder）"
fi
check_contains "agents/quick-coder.md" "直通道" "quick-coder 定位为直通道实施"
check_contains "agents/quick-coder.md" "不改流程规范文件" "quick-coder 禁止改规则文件"
if grep -q "YouZhiYuan.xcworkspace" "${REPO_DIR}/agents/quick-coder.md" 2>/dev/null; then
  fail "quick-coder 硬编码项目命令（应取 AGENTS.md 开发命令表）"
else
  pass "quick-coder 不含硬编码项目命令"
fi
check_contains "workflow.md" "work/changelog" "workflow 要求直通道留痕"
check_contains "workflow.md" ".opencode/changelog" "workflow 要求规则迭代记录"
check_contains "work/README.md" "changelog" "work README 定义 changelog 载体"
check_contains "agents/reviewer.md" "快审模式" "reviewer 定义快审模式"
check_contains "workflow.md" "子代理摩擦上报" "workflow 集中定义摩擦上报"
DUP=0
for a in planner annotater coder reviewer quick-coder; do
  if grep -q "收尾自检（规则摩擦上报" "${REPO_DIR}/agents/${a}.md" 2>/dev/null; then
    fail "agents/${a}.md 仍保留重复的收尾自检正文（应指向 workflow 第九节）"
    DUP=1
  fi
done
[ $DUP -eq 0 ] && pass "各 agent 摩擦上报已收敛为指针"

# 体量只告警（不设硬上限）：超过提示线就指出下沉方向，不阻塞、不为凑数砍有效规则
WF_CHARS=$(wc -m < "${REPO_DIR}/workflow.md" | tr -d ' ')
if [ "$WF_CHARS" -gt 10000 ]; then
  warn "workflow.md 体量 ${WF_CHARS} 字符 > 10000（考虑把细则下沉到 work/README 或 friction-log）"
else
  pass "workflow.md 体量 ${WF_CHARS} 字符（提示线 10000，非硬上限）"
fi

# 重复正文：同一 ≥30 字整行出现在 2+ 份常驻文件中 → 告警（单一事实源被破坏）
DUP_LINES=$(python3 - "${REPO_DIR}" <<'PYEOF'
import os
import sys
from collections import defaultdict

repo = sys.argv[1]
d = defaultdict(list)
for name in ("workflow.md", "AGENTS.md", "PROFILE.md"):
    path = os.path.join(repo, name)
    if not os.path.exists(path):
        continue
    with open(path, encoding="utf-8") as fh:
        for i, line in enumerate(fh, 1):
            s = line.strip().lstrip("-*|> ").strip()
            if len(s) >= 30:
                d[s].append(f"{name}:{i}")
for s, loc in d.items():
    if len(loc) > 1:
        print(" | ".join(loc) + " :: " + s[:60])
PYEOF
)
if [ -n "$DUP_LINES" ]; then
  warn "常驻层出现重复正文（应留单一事实源 + 指针）："
  echo "$DUP_LINES" | head -10 | sed 's/^/      /'
else
  pass "常驻层无跨文件重复正文"
fi

# ============================================================
# 14. 模板头部可放行性（模板 ↔ check_handoff.sh 契约）
# ============================================================
echo ""
echo "=== 14. 模板头部可放行性 ==="

GATE_SMOKE_DIR="$(mktemp -d)"
for tmpl in plan_template_swift_feature.md plan_template_swift_refactor.md; do
  src="${REPO_DIR}/work/template/${tmpl}"
  if [ ! -f "$src" ]; then
    fail "${tmpl} 不存在"
    continue
  fi

  # 14.1 版本号行必须是纯 v{占位}，行尾不得跟说明文字（否则 release 的 sed 失配并回滚）
  if head -10 "$src" | grep -qE '^> 版本号：v\{\{[^}]*\}\}[[:space:]]*$'; then
    pass "${tmpl} 版本号行格式可放行"
  else
    fail "${tmpl} 版本号行不是纯 v{占位}（行尾说明会让 check_handoff.sh release 回滚）"
  fi

  # 14.2 用模板头部真跑一次 release，断言产出「实施中」的新版
  smoke="${GATE_SMOKE_DIR}/${tmpl%.md}"
  mkdir -p "$smoke"
  head -30 "$src" \
    | sed -E -e 's/\{\{规划中[^}]*\}\}/规划中/' \
             -e 's/\{\{未开始[^}]*\}\}/已完成/' \
             -e 's/\{\{YYYY-MM-DD\}\}/2026-01-01/' \
             -e 's/^> 版本号：v\{\{[^}]*\}\}.*$/> 版本号：v1.0.0/' \
    > "${smoke}/plan-v1.0.0.md"

  if GATE_LOG="${GATE_SMOKE_DIR}/gate.log" bash "${REPO_DIR}/scripts/check_handoff.sh" "${smoke}/plan-v1.0.0.md" release > "${GATE_SMOKE_DIR}/out.log" 2>&1; then
    if [ -f "${smoke}/plan-v1.0.1.md" ] && grep -q '^> 状态：实施中' "${smoke}/plan-v1.0.1.md"; then
      pass "${tmpl} 头部可放行（release → 实施中）"
    else
      fail "${tmpl} release 返回 0 但产物状态不是「实施中」"
    fi
  else
    fail "${tmpl} 头部无法通过 release 门禁（模板与脚本契约已脱节）"
    tail -5 "${GATE_SMOKE_DIR}/out.log" | sed 's/^/      /'
  fi
done
rm -rf "$GATE_SMOKE_DIR"

# ============================================================
# 15. 自定义命令检查（commands/）
# ============================================================
echo ""
echo "=== 15. 自定义命令检查 ==="

if [ -d "${REPO_DIR}/commands" ]; then
  pass "commands/ 目录存在"
else
  warn "commands/ 目录不存在（无自定义命令，init.sh 将跳过）"
fi

for cmd_file in "${REPO_DIR}/commands/"*.md; do
  [ -f "$cmd_file" ] || continue
  cmd_name="$(basename "$cmd_file" .md)"
  echo ""
  echo "--- ${cmd_name} ---"

  if echo "$cmd_name" | grep -qE '^[a-z][a-z0-9-]*$'; then
    pass "命令名为小写 kebab-case"
  else
    fail "命令名 $(cmd_name) 须为小写字母、数字和 -"
  fi

  if head -1 "$cmd_file" | grep -q '^---$'; then
    pass "frontmatter 起始标记"
  else
    fail "frontmatter 起始标记缺失"
    continue
  fi

  FM=$(awk 'BEGIN{c=0} /^---$/{c++; if(c==2)exit; next} {print}' "$cmd_file")

  if echo "$FM" | grep -q '^description:'; then
    pass "description 存在"
  else
    fail "description 缺失"
  fi

  if echo "$FM" | grep -q '^subtask:'; then
    fail "仍在使用废弃别名 subtask（应改为 agent）"
  else
    pass "未使用废弃别名 subtask"
  fi
done

check_contains "commands/audit-agents.md" "只审计" "audit-agents 声明只审计"
check_contains "commands/audit-agents.md" "上次审计对账" "audit-agents 含上次审计对账"
check_contains "commands/audit-agents.md" "Top 5 阻断项" "audit-agents 要求 Top 5 置顶"

# ============================================================
# 结果汇总
# ============================================================
echo ""
echo "========================================"
if [ $ERRORS -eq 0 ] && [ $WARNINGS -eq 0 ]; then
  echo -e "${GREEN}全部通过: 0 错误, 0 警告${NC}"
  exit 0
elif [ $ERRORS -eq 0 ]; then
  echo -e "${YELLOW}通过 (有警告): 0 错误, ${WARNINGS} 警告${NC}"
  exit 0
else
  echo -e "${RED}未通过: ${ERRORS} 错误, ${WARNINGS} 警告${NC}"
  exit 1
fi