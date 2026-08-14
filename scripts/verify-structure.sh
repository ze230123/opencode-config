#!/bin/bash
# 第 1 层：静态结构验证
# 检查所有 SKILL.md、agent、review 模板、plan 模板的格式完整性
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
    warn "Positive 测试用例: ${pos_count} 个 (建议 ≥3)"
  fi
  if [ "$neg_count" -ge 3 ] 2>/dev/null; then
    pass "Negative 测试用例: ${neg_count} 个 (≥3)"
  else
    warn "Negative 测试用例: ${neg_count} 个 (建议 ≥3)"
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

  # 2.6 annotater 特殊检查：permission bash: deny
  if [ "$agent_name" = "annotater" ]; then
    if echo "$FM" | tr -d ' ' | grep -q 'bash:deny'; then
      pass "annotater 权限: bash: deny"
    else
      fail "annotater 须设置 permission: bash: deny"
    fi
  fi
done

# ============================================================
# 3. Review 模板检查
# ============================================================
echo ""
echo "=== 3. Review 模板检查 ==="

for review_file in "${REPO_DIR}/reviews/template/"*.md; do
  [ -f "$review_file" ] || continue
  review_name="$(basename "$review_file")"

  echo ""
  echo "--- ${review_name} ---"

  # 3.1 检查表存在
  check_count=$(grep -c '✅ / ❌ / N/A' "$review_file" 2>/dev/null || true)
  if [ "$check_count" -ge 1 ] 2>/dev/null; then
    pass "检查表存在 (${check_count} 项)"
  else
    warn "未找到检查表 (✅ / ❌ / N/A)"
  fi

  # 3.2 必要章节（仅 code_review_template.md）
  if [ "$review_name" = "code_review_template.md" ]; then
    for section in "命名规范检查" "项目结构检查" "编码规范检查" "注释规范检查"; do
      if grep -q "$section" "$review_file"; then
        pass "章节: ${section}"
      else
        warn "缺少章节: ${section}"
      fi
    done
  else
    pass "非代码审查模板，跳过章节检查"
  fi
done

# ============================================================
# 4. Plan 模板检查
# ============================================================
echo ""
echo "=== 4. Plan 模板检查 ==="

for plan_file in "${REPO_DIR}/plans/template/"*.md; do
  [ -f "$plan_file" ] || continue
  plan_name="$(basename "$plan_file")"

  echo ""
  echo "--- ${plan_name} ---"

  # 4.1 Skill 调用要求
  if grep -q 'Skill 调用要求' "$plan_file"; then
    pass "Skill 调用要求章节"
  else
    warn "缺少 Skill 调用要求章节"
  fi

  # 4.2 规划阶段自校验
  if grep -q '规划阶段自校验' "$plan_file"; then
    pass "规划阶段自校验"
  else
    warn "缺少规划阶段自校验"
  fi

  # 4.3 实施前检查清单
  if grep -q '实施前检查清单' "$plan_file"; then
    pass "实施前检查清单"
  else
    warn "缺少实施前检查清单"
  fi

  # 4.4 验证要点
  if grep -q '验证要点' "$plan_file"; then
    pass "验证要点章节"
  else
    warn "缺少验证要点章节"
  fi
done

# ============================================================
# 5. 关键文件存在性
# ============================================================
echo ""
echo "=== 5. 关键文件存在性 ==="

for f in "workflow.md" "agents-guide.md" "AGENTS.md"; do
  if [ -f "${REPO_DIR}/${f}" ]; then
    pass "${f}"
  else
    fail "${f} 不存在"
  fi
done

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