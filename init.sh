#!/bin/bash
# opencode 项目初始化脚本
# 将团队 opencode 配置复制到目标项目
# 用法:
#   本地: ./init.sh /path/to/project
#   远程: curl -sL https://raw.githubusercontent.com/ze230123/opencode-config/main/init.sh | bash -s /path/to/project
# 选项:
#   --all-skills    跳过 skill 选择，安装全部 skill（用于非交互/CI 场景）

set -e

TARGET=""
ALL_SKILLS=0
while [ $# -gt 0 ]; do
  case "$1" in
    --all-skills) ALL_SKILLS=1 ;;
    --help|-h)
      echo "用法: init.sh [--all-skills] [目标目录]"
      echo "  --all-skills    跳过 skill 选择，安装全部 skill"
      exit 0
      ;;
    -*) echo "未知选项: $1" >&2; exit 1 ;;
    *) [ -z "$TARGET" ] && TARGET="$1" ;;
  esac
  shift
done
TARGET="${TARGET:-.}"

if [ ! -d "${TARGET}" ]; then
  echo "错误: 目录 ${TARGET} 不存在"
  exit 1
fi

# 确定脚本所在目录
if [ -n "${BASH_SOURCE[0]}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
else
  REPO_URL="${OPENCODE_CONFIG_REPO:-https://github.com/ze230123/opencode-config.git}"
  SCRIPT_DIR="$(mktemp -d)"
  echo "==> 克隆配置仓库..."
  if ! git clone --depth 1 "${REPO_URL}" "${SCRIPT_DIR}"; then
    echo "错误: 无法克隆 ${REPO_URL}"
    rm -rf "${SCRIPT_DIR}"
    exit 1
  fi
  CLEANUP=1
fi

echo "==> 初始化 opencode 配置到 ${TARGET}"

# .opencode/workflow.md（工作流约束）
if [ -f "${SCRIPT_DIR}/workflow.md" ]; then
  mkdir -p "${TARGET}/.opencode"
  if [ -f "${TARGET}/.opencode/workflow.md" ]; then
    cp "${SCRIPT_DIR}/workflow.md" "${TARGET}/.opencode/workflow.md"
    echo "  更新 .opencode/workflow.md"
  else
    cp "${SCRIPT_DIR}/workflow.md" "${TARGET}/.opencode/workflow.md"
    echo "  复制 .opencode/workflow.md（工作流约束）"
  fi
fi

# .opencode/agents
mkdir -p "${TARGET}/.opencode/agents"
for old in "${TARGET}/.opencode/agents/"*.md; do
  [ -f "$old" ] && [ ! -f "${SCRIPT_DIR}/agents/$(basename "$old")" ] && rm "$old" && echo "  删除 agents/$(basename "$old")（源中已不存在）"
done
for f in "${SCRIPT_DIR}/agents/"*.md; do
  [ -f "$f" ] && cp "$f" "${TARGET}/.opencode/agents/" && echo "  复制 agents/$(basename "$f")"
done

# image-reader 视觉模型配置（从全局配置读取模型列表，交互选择后注入 frontmatter）
IMAGE_READER_MD="${TARGET}/.opencode/agents/image-reader.md"
if [ "${ALL_SKILLS}" = "1" ]; then
  echo "  image-reader 模型配置跳过（非交互模式，继承 primary 模型）"
else
  GLOBAL_CFG=""
  for cfg in ~/.config/opencode/opencode.json ~/.config/opencode/opencode.jsonc; do
    [ -f "$cfg" ] && GLOBAL_CFG="$cfg" && break
  done
  if [ -n "$GLOBAL_CFG" ]; then
    MODELS=$(python3 - "$GLOBAL_CFG" <<'PYEOF' 2>/dev/null || true
import json, re, sys
raw = open(sys.argv[1]).read()
try:
    cfg = json.loads(raw)
except json.JSONDecodeError:
    def _strip(s):
        out=[]; i=0; st=False; esc=False
        while i < len(s):
            c = s[i]
            if st:
                if esc: esc=False
                elif c == '\\': esc=True
                elif c == '"': st=False
                out.append(c); i+=1; continue
            if c == '"': st=True; out.append(c); i+=1; continue
            if c == '/' and i+1 < len(s):
                if s[i+1] == '/':
                    while i < len(s) and s[i] != '\n': i+=1
                    continue
                if s[i+1] == '*':
                    i+=2
                    while i+1 < len(s) and not (s[i]=='*' and s[i+1]=='/'): i+=1
                    i+=2; continue
            out.append(c); i+=1
        return ''.join(out)
    cfg = json.loads(_strip(raw))
out = []
for k in ('model', 'small_model'):
    v = cfg.get(k)
    if isinstance(v, str) and v:
        out.append((v, v, 0))
for pid, pcfg in (cfg.get('provider') or {}).items():
    for mid, m in ((pcfg or {}).get('models') or {}).items():
        name = (m or {}).get('name') or mid
        inp = ((m or {}).get('modalities') or {}).get('input') or []
        out.append((f'{pid}/{mid}', name, 1 if 'image' in inp else 0))
seen = set()
for i, n, v in out:
    if i in seen: continue
    seen.add(i)
    print(f'{i}\t{n}\t{v}')
PYEOF
)
  else
    MODELS=""
  fi
  echo ""
  echo "==> image-reader 视觉模型配置"
  if [ -n "$MODELS" ]; then
    MODEL_IDS=()
    i=0
    while IFS=$'\t' read -r id name vis; do
      [ -z "$id" ] && continue
      MODEL_IDS+=("$id")
      i=$((i+1))
      tag=""
      [ "$vis" = "1" ] && tag="  [视觉]"
      printf "  [%d] %-42s %s%s\n" "$i" "$id" "$name" "$tag"
    done <<< "$MODELS"
    echo "  （输入序号选择，建议选 [视觉] 标注的；留空=跳过，继承 primary 模型）"
    read -p "  选择: " sel </dev/tty
    if [ -n "$sel" ]; then
      case "$sel" in
        *[!0-9]*) echo "  忽略无效输入: $sel" ;;
        *)
          if [ "$sel" -ge 1 ] 2>/dev/null && [ "$sel" -le "${#MODEL_IDS[@]}" ] 2>/dev/null; then
            CHOSEN_MODEL="${MODEL_IDS[$((sel-1))]}"
            python3 - "${IMAGE_READER_MD}" "${CHOSEN_MODEL}" <<'PYEOF' 2>/dev/null || true
import re, sys
p, mid = sys.argv[1], sys.argv[2]
s = open(p).read()
fm = re.compile(r'(\A---\n)(.*?)(\n---)', re.S)
def repl(m):
    head, body, tail = m.group(1), m.group(2), m.group(3)
    if re.search(r'^model:', body, re.M):
        body = re.sub(r'^model:.*$', 'model: ' + mid, body, flags=re.M)
    elif re.search(r'^mode: subagent$', body, re.M):
        body = re.sub(r'(^mode: subagent$)', r'\1\nmodel: ' + mid, body, count=1, flags=re.M)
    else:
        body = body + '\nmodel: ' + mid
    return head + body + tail
s = fm.sub(repl, s, count=1)
open(p, 'w').write(s)
PYEOF
            echo "  image-reader model: ${CHOSEN_MODEL}"
          else
            echo "  序号超出范围，跳过"
          fi
          ;;
      esac
    else
      echo "  image-reader 未配置 model（继承 primary）"
    fi
  else
    echo "  未读取到全局配置中的模型（~/.config/opencode/opencode.json）"
    echo "  跳过——image-reader 将继承 primary 模型（需该模型支持视觉，否则手动配置 model）"
  fi
fi

# .opencode/agents-guide.md
[ -f "${SCRIPT_DIR}/agents-guide.md" ] && cp "${SCRIPT_DIR}/agents-guide.md" "${TARGET}/.opencode/" && echo "  复制 agents-guide.md"

# .opencode/skills
mkdir -p "${TARGET}/.opencode/skills"

# 收集源中的 skill 列表及其简短描述（取 description 第一个中文句号前的内容）
SKILL_NAMES=()
SKILL_SUMMARIES=()
for d in "${SCRIPT_DIR}/skills/"*/; do
  [ -d "$d" ] || continue
  name="$(basename "$d")"
  summary="$(awk -F'"' '/^description:/{print $2; exit}' "${d}SKILL.md" 2>/dev/null | awk -F'。' '{print $1}')"
  [ -z "$summary" ] && summary="(无描述)"
  SKILL_NAMES+=("$name")
  SKILL_SUMMARIES+=("$summary")
done

# 决定安装哪些 skill（SELECTED_STR 用首尾空格包裹，便于 case 匹配）
SELECTED_STR=""
if [ "${ALL_SKILLS}" = "1" ] || [ ${#SKILL_NAMES[@]} -eq 0 ]; then
  for name in "${SKILL_NAMES[@]}"; do SELECTED_STR="${SELECTED_STR} ${name}"; done
else
  echo ""
  echo "==> 选择要安装的 Skills"
  echo "  （输入序号，逗号或空格分隔，如 1,3,5；留空=全部安装）"
  n=${#SKILL_NAMES[@]}
  for i in "${!SKILL_NAMES[@]}"; do
    printf "  [%d] %-22s %s\n" "$((i+1))" "${SKILL_NAMES[$i]}" "${SKILL_SUMMARIES[$i]}"
  done
  read -p "  选择: " selection </dev/tty
  if [ -z "$selection" ]; then
    for name in "${SKILL_NAMES[@]}"; do SELECTED_STR="${SELECTED_STR} ${name}"; done
  else
    # 把中英文逗号统一转成空格后再遍历
    for num in $(echo "$selection" | tr ',，' '   '); do
      case "$num" in
        *[!0-9]*) echo "  忽略无效序号: $num" ;;
        *)
          if [ "$num" -ge 1 ] 2>/dev/null && [ "$num" -le "$n" ] 2>/dev/null; then
            SELECTED_STR="${SELECTED_STR} ${SKILL_NAMES[$((num-1))]}"
          else
            echo "  忽略超出范围的序号: $num"
          fi
          ;;
      esac
    done
  fi
fi
SELECTED_STR=" ${SELECTED_STR} "

# 清理：源中已不存在的目录（与用户选择无关，源删了才删）
for old in "${TARGET}/.opencode/skills/"*/; do
  [ -d "$old" ] || continue
  oldname="$(basename "$old")"
  if [ ! -d "${SCRIPT_DIR}/skills/${oldname}" ]; then
    rm -rf "$old" && echo "  删除 skills/${oldname}（源中已不存在）"
  fi
done

# 安装选中的 skill；未选中的保留不动
for i in "${!SKILL_NAMES[@]}"; do
  name="${SKILL_NAMES[$i]}"
  case "${SELECTED_STR}" in
    *" ${name} "*)
      mkdir -p "${TARGET}/.opencode/skills/${name}"
      cp "${SCRIPT_DIR}/skills/${name}/SKILL.md" "${TARGET}/.opencode/skills/${name}/"
      echo "  复制 skills/${name}/SKILL.md"
      ;;
  esac
done

# work/template（统一工作目录模板）
mkdir -p "${TARGET}/work/template"
for old in "${TARGET}/work/template/"*.md; do
  [ -f "$old" ] && [ ! -f "${SCRIPT_DIR}/work/template/$(basename "$old")" ] && rm "$old" && echo "  删除 work/template/$(basename "$old")（源中已不存在）"
done
for f in "${SCRIPT_DIR}/work/template/"*.md; do
  [ -f "$f" ] && cp "$f" "${TARGET}/work/template/" && echo "  复制 work/template/$(basename "$f")"
done

# work/README.md（工作目录说明，覆盖更新）
if [ -f "${SCRIPT_DIR}/work/README.md" ]; then
  mkdir -p "${TARGET}/work"
  cp "${SCRIPT_DIR}/work/README.md" "${TARGET}/work/README.md"
  echo "  复制 work/README.md（工作目录说明）"
fi

# .gitignore 确保 tmp/（临时文件目录：截图/素材落点，与 work/ 结构化文档目录无关）
GITIGNORE="${TARGET}/.gitignore"
if grep -qE '^[[:space:]]*/?tmp/?[[:space:]]*$' "${GITIGNORE}" 2>/dev/null; then
  :
elif [ -f "${GITIGNORE}" ]; then
  printf '\n# opencode 临时文件目录（截图/素材等，与 work/ 结构化文档无关）\ntmp/\n' >> "${GITIGNORE}"
  echo "  .gitignore 追加 tmp/（临时文件目录）"
else
  printf '# opencode 临时文件目录（截图/素材等，与 work/ 结构化文档无关）\ntmp/\n' > "${GITIGNORE}"
  echo "  生成 .gitignore（含 tmp/）"
fi

# 清理旧版分散模板目录（plans/template、reviews/template 已并入 work/template）
for old_dir in "plans/template" "reviews/template"; do
  if [ -d "${TARGET}/${old_dir}" ]; then
    rm -rf "${TARGET}/${old_dir}"
    echo "  删除 ${old_dir}/（模板已并入 work/template）"
  fi
done
for parent in "plans" "reviews"; do
  if [ -d "${TARGET}/${parent}" ]; then
    if [ -z "$(ls -A "${TARGET}/${parent}")" ]; then
      rmdir "${TARGET}/${parent}"
      echo "  删除空目录 ${parent}/"
    else
      echo "  提示: ${parent}/ 下有未迁移文档，请手动迁移到 work/active/{模块名}/{功能名}/ 后删除"
    fi
  fi
done

# PROFILE.md
if [ ! -f "${TARGET}/PROFILE.md" ]; then
  echo ""
  echo "==> 配置个人信息"
  read -p "  你的名字（如：小明）: " PROFILE_NAME </dev/tty
  read -p "  你的称呼（如：明哥）: " PROFILE_NICKNAME </dev/tty
  [ -z "${PROFILE_NICKNAME}" ] && PROFILE_NICKNAME="${PROFILE_NAME}"

  if [ -f "${SCRIPT_DIR}/PROFILE.example.md" ]; then
    sed -e "s|{名字}|${PROFILE_NAME}|g" -e "s|{称呼}|${PROFILE_NICKNAME}|g" \
      "${SCRIPT_DIR}/PROFILE.example.md" > "${TARGET}/PROFILE.md"
    echo "  生成 PROFILE.md（基于 PROFILE.example.md）"
  else
    cat > "${TARGET}/PROFILE.md" << PROFILEEOF
# PROFILE.md

## 身份

- **名字：** ${PROFILE_NAME}
- **称呼：** ${PROFILE_NICKNAME}
- **定位：** iOS 高级开发工程师

> 注：PROFILE.example.md 未找到，生成了精简版。完整版请从 opencode-config 仓库复制后替换。
PROFILEEOF
    echo "  生成 PROFILE.md（精简版，建议补全）"
  fi
fi

# opencode.json
OPENCODE_JSON="${TARGET}/opencode.json"
if [ -f "${OPENCODE_JSON}" ]; then
  UPDATED=$(python3 -c "
import json
try:
  cfg = json.load(open('${OPENCODE_JSON}'))
  changed = False
  instr = cfg.get('instructions', [])
  for item in ['.opencode/workflow.md', 'PROFILE.md']:
    if item not in instr:
      instr.append(item)
      changed = True
  cfg['instructions'] = instr
  mcp = cfg.get('mcp', {})
  if 'xcode' not in mcp:
    mcp['xcode'] = {'type': 'local', 'command': ['xcrun', 'mcpbridge']}
    cfg['mcp'] = mcp
    changed = True
  if changed:
    json.dump(cfg, open('${OPENCODE_JSON}', 'w'), indent=2, ensure_ascii=False)
    print('updated')
  else:
    print('exists')
except Exception:
  print('error')
" 2>/dev/null || echo "error")
  if [ "${UPDATED}" = "updated" ]; then
    echo "  更新 opencode.json（已添加 .opencode/workflow.md / PROFILE.md / xcode mcp）"
  elif [ "${UPDATED}" = "error" ]; then
    echo "  警告: opencode.json 解析失败，请手动配置"
  fi
else
  cat > "${OPENCODE_JSON}" << 'OPENCODE_EOF'
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "xcode": {
      "type": "local",
      "command": [
        "xcrun",
        "mcpbridge"
      ]
    }
  },
  "instructions": [
    ".opencode/workflow.md",
    "PROFILE.md"
  ]
}
OPENCODE_EOF
  echo "  生成 opencode.json"
fi

# 清理临时克隆
[ -n "${CLEANUP}" ] && rm -rf "${SCRIPT_DIR}"

echo "==> 完成"
echo ""
echo "后续步骤:"
echo "  1. 确保 .opencode/ 已加入 git"
echo "  2. 运行 opencode 开始使用"
