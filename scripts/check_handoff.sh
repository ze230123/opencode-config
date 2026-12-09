#!/bin/bash
# check_handoff.sh — plan 交接机械校验（主 Agent 派 coder / reviewer 前必跑；随 init.sh 安装至项目 Scripts/）
#
# 校验项：
#   1. plan 头部「状态」为标准状态值（规划中/实施中/review 中/review 打回/已完成/已废弃）
#   2. 头部「版本号」与文件名版本一致，且是同目录内版本号最高的 plan-v*.md（语义逐段比较，非字典序）
#   3. 角色门禁：
#      - coder   ：状态 ∈ {实施中, review 打回}；实施中时「批注轮次」须为「已完成」，
#                  且无残留批注标记（🔴 批注/否决、🟡 补充、🔵 流程图、⏸️ don't implement yet
#                  —— annotater 修正后应已全部清理）
#      - reviewer：状态 = review 中
#   4. release 放行（用户说「执行」后、派 coder 前）：状态 = 规划中 + 批注轮次 = 已完成 +
#      无残留批注标记 → 修订号 +1 产生新版 plan（状态：实施中），旧文件原样保留。
#      校验失败（非规划态二次放行 / 轮次未完成 / 残留标记 / 目标文件已存在 / 产物头部改写失败）
#      一律非 0 退出；升版产物复核失败时回滚（rm 产物），不留半成品。
#
# 用法：check_handoff.sh <plan.md 路径> <coder|reviewer|release>
# 退出码：0 = 通过（release 时同时完成升版，输出新 plan 路径）；1 = 校验失败（输出明细）；2 = 用法错误
# 负向验证：错路径 / 低版本 / 非法状态 / 残留批注 / 角色不符 / 二次放行均须以非 0 退出（交付时已实跑，日志见 tmp/）
#
# 实现备注：消息串内变量一律 ${...} 花括号包裹——macOS bash 3.2 双引号里 $var 紧跟
# 全角字符（（ 」 ，等）会把多字节首字节吞进变量名，报 unbound variable。

set -u

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
REPO_ROOT=$(dirname "$SCRIPT_DIR")
GATE_LOG="${GATE_LOG:-${REPO_ROOT}/.opencode/gate.log}"

# 门禁调用记录（TSV：时间 / plan 相对路径 / 角色 / 结果 / 状态 / 批注轮次 / 版本 / 原因）
# 供迭代时统计门禁拦截分布；写入失败不阻断校验。
log_gate() {
  local result="$1" reason="${2:-}" rel="" plan_abs=""
  if [ -n "${PLAN:-}" ] && [ -e "${PLAN}" ]; then
    plan_abs="$(cd "$(dirname "${PLAN}")" 2>/dev/null && pwd)/$(basename "${PLAN}")"
  else
    plan_abs="${PLAN:-}"
  fi
  case "${plan_abs}" in
    "${REPO_ROOT}"/*) rel="${plan_abs#"${REPO_ROOT}"/}" ;;
    *) rel="${plan_abs}" ;;
  esac
  mkdir -p "$(dirname "${GATE_LOG}")" 2>/dev/null || true
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$(date '+%Y-%m-%dT%H:%M:%S%z')" "${rel}" "${ROLE:-}" "${result}" \
    "${STATUS:-}" "${ROUND:-}" "${FILE_VER:-}" "${reason}" >> "${GATE_LOG}" 2>/dev/null || true
}

PLAN="${1:-}"
ROLE="${2:-}"

if [ -z "$PLAN" ] || { [ "$ROLE" != "coder" ] && [ "$ROLE" != "reviewer" ] && [ "$ROLE" != "release" ]; }; then
  log_gate ERROR "用法错误"
  echo "用法: $0 <plan.md 路径> <coder|reviewer|release>"
  exit 2
fi
if [ ! -f "$PLAN" ]; then
  log_gate FAIL "plan 文件不存在"
  echo "❌ plan 文件不存在: ${PLAN}"
  exit 1
fi

fail() { log_gate FAIL "$1"; echo "❌ $1"; exit 1; }

# ── 1. 头部字段（前 30 行 blockquote 头区）─────────────────────────
HEADER=$(head -30 "$PLAN")
STATUS=$(echo "$HEADER" | grep -E '^>.*状态[:：]' | head -1 | sed -E 's/.*状态[:：][[:space:]]*//; s/^[[:space:]*]+//; s/[[:space:]]*$//; s/`//g')
ROUND=$(echo "$HEADER" | grep -E '^>.*批注轮次[:：]' | head -1 | sed -E 's/.*批注轮次[:：][[:space:]]*//; s/^[[:space:]*]+//; s/[[:space:]]*$//; s/`//g')
HEADER_VER=$(echo "$HEADER" | grep -E '^>.*版本号[:：]' | head -1 | grep -oE 'v[0-9]+\.[0-9]+\.[0-9]+' | head -1)

case "$STATUS" in
  "规划中"|"实施中"|"review 中"|"review 打回"|"已完成"|"已废弃") ;;
  *) fail "头部状态缺失或非法：「${STATUS:-（未找到）}」；标准值：规划中/实施中/review 中/review 打回/已完成/已废弃" ;;
esac

# ── 2. 版本一致 + 目录内最高（语义逐段比较，非字典序）──────────────
DIR=$(dirname "$PLAN")
BASE=$(basename "$PLAN")
echo "$BASE" | grep -qE '^plan-v[0-9]+\.[0-9]+\.[0-9]+\.md$' || fail "文件名不符合 plan-v{主.次.修订}.md：${BASE}"
FILE_VER="v$(echo "$BASE" | sed -E 's/^plan-v([0-9]+\.[0-9]+\.[0-9]+)\.md$/\1/')"
[ "$HEADER_VER" = "$FILE_VER" ] || fail "头部版本号（${HEADER_VER:-未找到}）与文件名版本（${FILE_VER}）不一致"

ver_key() { basename "$1" .md | sed -E 's/^plan-v//' | awk -F. '{printf "%06d.%06d.%06d", $1, $2, $3}'; }
BEST="$BASE"; BEST_KEY=$(ver_key "$PLAN")
for f in "$DIR"/plan-v*.md; do
  [ -f "$f" ] || continue
  k=$(ver_key "$f")
  if [[ "$k" > "$BEST_KEY" ]]; then BEST_KEY="$k"; BEST="$(basename "$f")"; fi
done
[ "$BEST" = "$BASE" ] || fail "非目录内最高版本：${BASE}（存在更高版本 ${BEST}）；禁止把旧版 plan 交给 coder / reviewer"

# ── release：放行（干净度校验 + 升版，规划中 → 实施中）────────────────
if [ "$ROLE" = "release" ]; then
  [ "$STATUS" = "规划中" ] || fail "release 门禁：状态须为「规划中」，实际「${STATUS}」（已放行 / 非规划态的 plan 禁止二次放行）"
  case "$ROUND" in
    已完成*) ;;
    *) fail "release 门禁：批注轮次为「${ROUND:-（未找到）}」，须为「已完成」" ;;
  esac
  MARKERS=$(grep -nE -e '^> ?(🔴|🟡|🔵)' -e '^>.*don.t implement yet' "$PLAN")
  if [ -n "$MARKERS" ]; then
    log_gate FAIL "残留批注标记"
    echo "❌ release 门禁：残留未清理批注标记（annotater 修正后应全部清理）："
    echo "$MARKERS" | head -20
    exit 1
  fi
  NEW_VER=$(echo "$FILE_VER" | awk -F. '{sub(/^v/, "", $1); printf "v%d.%d.%d", $1, $2, $3 + 1}')
  NEW_PLAN="$DIR/plan-${NEW_VER}.md"
  [ -e "$NEW_PLAN" ] && fail "升版目标已存在：${NEW_PLAN}，禁止覆盖"
  sed -E -e 's/^(>[[:space:]]*状态[:：][[:space:]]*[`* ]*)[^`*[:space:]]+([`* ]*)$/\1实施中\2/' \
         -e 's/^(>[[:space:]]*版本号[:：][[:space:]]*[`* ]*)v[0-9]+\.[0-9]+\.[0-9]+([`* ]*)$/'"\1${NEW_VER}\2/" \
         "$PLAN" > "$NEW_PLAN"
  NEW_STATUS=$(head -30 "$NEW_PLAN" | grep -E '^>.*状态[:：]' | head -1 | sed -E 's/.*状态[:：][[:space:]]*//; s/^[[:space:]*]+//; s/[[:space:]]*$//; s/`//g')
  NEW_VER_HDR=$(head -30 "$NEW_PLAN" | grep -E '^>.*版本号[:：]' | head -1 | sed -E 's/.*版本号[:：][[:space:]]*//; s/^[[:space:]*]+//; s/[[:space:]]*$//; s/`//g')
  if [ "$NEW_STATUS" != "实施中" ] || [ "$NEW_VER_HDR" != "$NEW_VER" ]; then
    rm -f "$NEW_PLAN"
    fail "升版产物头部复核未通过（状态=「${NEW_STATUS}」版本=「${NEW_VER_HDR}」），已回滚；请人工核对头部格式后重试"
  fi
  echo "✅ 放行成功：${BASE} → ${NEW_VER}（状态：实施中，批注轮次：${ROUND}）"
  echo "新 plan 路径：${NEW_PLAN}（主 Agent 用此路径派 coder）"
  log_gate PASS ""
  exit 0
fi

# ── 3. 角色门禁 ────────────────────────────────────────────────────
if [ "$ROLE" = "reviewer" ]; then
  [ "$STATUS" = "review 中" ] || fail "reviewer 门禁：状态须为「review 中」，实际「${STATUS}」（coder 完成实施后才会置 review 中）"
else
  case "$STATUS" in
    "实施中")
      case "$ROUND" in
        已完成*) ;;
        *) fail "coder 门禁：状态「实施中」但批注轮次为「${ROUND:-（未找到）}」，须为「已完成」（release 放行后才可实施）" ;;
      esac
      MARKERS=$(grep -nE -e '^> ?(🔴|🟡|🔵)' -e '^>.*don.t implement yet' "$PLAN")
      if [ -n "$MARKERS" ]; then
        log_gate FAIL "残留批注标记"
        echo "❌ coder 门禁：实施中 plan 残留批注标记（annotater 修正后应全部清理）："
        echo "$MARKERS" | head -20
        exit 1
      fi
      ;;
    "review 打回") ;;
    *) fail "coder 门禁：状态须为「实施中」或「review 打回」，实际「${STATUS}」" ;;
  esac
fi

echo "✅ 交接校验通过：${BASE} → ${ROLE}（状态：${STATUS}，目录内最高版本 ${HEADER_VER}）"
log_gate PASS ""
