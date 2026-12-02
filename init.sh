#!/bin/bash
# opencode 项目初始化脚本（OpenCode V2）
# 将团队 opencode 配置复制到目标项目
# 用法:
#   本地: ./init.sh /path/to/project
#   远程: curl -sL https://raw.githubusercontent.com/ze230123/opencode-config/main/init.sh | bash -s /path/to/project
# 选项:
#   --all-skills    非交互模式：安装全部 skill，跳过所有提问（用于 CI）

set -e

TARGET=""
ALL_SKILLS=0
while [ $# -gt 0 ]; do
  case "$1" in
    --all-skills) ALL_SKILLS=1 ;;
    --help|-h)
      echo "用法: init.sh [--all-skills] [目标目录]"
      echo "  --all-skills    非交互模式：安装全部 skill，跳过所有提问"
      exit 0
      ;;
    -*) echo "未知选项: $1" >&2; exit 1 ;;
    *)
      if [ -z "$TARGET" ]; then
        TARGET="$1"
      fi
      ;;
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

echo "==> 初始化 OpenCode V2 配置到 ${TARGET}"

# 交互模式检测：--all-skills 或无可用终端时自动降级为非交互
INTERACTIVE=1
if [ "${ALL_SKILLS}" = "1" ]; then
  INTERACTIVE=0
fi
if [ "${INTERACTIVE}" = "1" ] && ! (exec 9</dev/tty) 2>/dev/null; then
  INTERACTIVE=0
  echo "  未检测到可用终端，自动切换非交互模式"
fi

OPENCODE_DIR="${TARGET}/.opencode"
MANIFEST="${OPENCODE_DIR}/.opencode-config-manifest"
MANIFEST_NEW="${OPENCODE_DIR}/.opencode-config-manifest.new"

# ------------------------------------------------------------
# 1. opencode.json（V2：instructions + mcp.servers.xcode）
# ------------------------------------------------------------
CFG=""
for c in "${TARGET}/.opencode/opencode.jsonc" "${TARGET}/.opencode/opencode.json" \
         "${TARGET}/opencode.jsonc" "${TARGET}/opencode.json"; do
  if [ -f "$c" ]; then CFG="$c"; break; fi
done

if [ -z "${CFG}" ]; then
  CFG="${TARGET}/opencode.json"
  cat > "${CFG}" << 'OPENCODE_EOF'
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "servers": {
      "xcode": {
        "type": "local",
        "command": [
          "xcrun",
          "mcpbridge"
        ]
      }
    }
  },
  "instructions": [
    ".opencode/workflow.md",
    "PROFILE.md"
  ]
}
OPENCODE_EOF
  echo "  生成 opencode.json（V2）"
else
  if MERGE_OUT=$(python3 - "${CFG}" << 'PYEOF'
import json, shutil, sys

path = sys.argv[1]
raw = open(path).read()

def strip_jsonc(s):
    """去掉 // 与 /* */ 注释，并删除对象/数组末尾逗号，兼容 JSONC。"""
    out = []
    i = 0
    in_str = False
    esc = False
    while i < len(s):
        c = s[i]
        if in_str:
            out.append(c)
            if esc:
                esc = False
            elif c == '\\':
                esc = True
            elif c == '"':
                in_str = False
            i += 1
            continue
        if c == '"':
            in_str = True
            out.append(c)
            i += 1
            continue
        if c == '/' and i + 1 < len(s):
            if s[i + 1] == '/':
                while i < len(s) and s[i] != '\n':
                    i += 1
                continue
            if s[i + 1] == '*':
                i += 2
                while i + 1 < len(s) and not (s[i] == '*' and s[i + 1] == '/'):
                    i += 1
                i += 2
                continue
        out.append(c)
        i += 1

    s = ''.join(out)
    out = []
    i = 0
    in_str = False
    esc = False
    while i < len(s):
        c = s[i]
        if in_str:
            out.append(c)
            if esc:
                esc = False
            elif c == '\\':
                esc = True
            elif c == '"':
                in_str = False
            i += 1
            continue
        if c == '"':
            in_str = True
            out.append(c)
            i += 1
            continue
        if c == ',':
            j = i + 1
            while j < len(s) and s[j] in ' \t\r\n':
                j += 1
            if j < len(s) and s[j] in '}]':
                i += 1
                continue
        out.append(c)
        i += 1
    return ''.join(out)

try:
    cfg = json.loads(raw)
except json.JSONDecodeError:
    try:
        cfg = json.loads(strip_jsonc(raw))
    except Exception as e:
        print(f"error:{e}")
        sys.exit(1)

changed = False

instructions = cfg.get('instructions')
if instructions is None:
    instructions = []
elif isinstance(instructions, str):
    instructions = [instructions]
elif not isinstance(instructions, list):
    print("error:instructions 不是数组")
    sys.exit(1)
for item in ('.opencode/workflow.md', 'PROFILE.md'):
    if item not in instructions:
        instructions.append(item)
        changed = True
cfg['instructions'] = instructions

mcp = cfg.get('mcp')
if not isinstance(mcp, dict):
    mcp = {}
servers = mcp.get('servers')
if not isinstance(servers, dict):
    servers = {}

# 旧版 V1 的 mcp.xcode 迁移到 mcp.servers.xcode
legacy = mcp.get('xcode')
if isinstance(legacy, dict) and 'xcode' not in servers:
    servers['xcode'] = legacy
    changed = True
if 'xcode' in mcp:
    mcp.pop('xcode', None)
    changed = True

if 'xcode' not in servers:
    servers['xcode'] = {'type': 'local', 'command': ['xcrun', 'mcpbridge']}
    changed = True
mcp['servers'] = servers
cfg['mcp'] = mcp

if '$schema' not in cfg:
    cfg['$schema'] = 'https://opencode.ai/config.json'
    changed = True

if changed:
    shutil.copyfile(path, path + '.bak')
    with open(path, 'w') as f:
        json.dump(cfg, f, indent=2, ensure_ascii=False)
        f.write('\n')
    print('updated')
else:
    print('exists')
PYEOF
  ); then
    case "${MERGE_OUT}" in
      updated) echo "  更新 ${CFG#"${TARGET}"/}（instructions + mcp.servers.xcode；原文件备份为 $(basename "${CFG}").bak）" ;;
      exists) : ;;
      *) echo "  ${MERGE_OUT}" ;;
    esac
  else
    echo "  错误: 无法解析 ${CFG#"${TARGET}"/}"
    echo "  ${MERGE_OUT}"
    echo "  请将目标配置文件改为合法 JSON/JSONC 后重试；本次未复制任何文件。"
    exit 1
  fi
fi

mkdir -p "${OPENCODE_DIR}" "${TARGET}/work/template"

# ------------------------------------------------------------
# 2. 按 manifest 清理源中已删除的旧文件（保留项目自定义文件）
# ------------------------------------------------------------
if [ -f "${MANIFEST}" ]; then
  while IFS= read -r rel || [ -n "${rel}" ]; do
    if [ -z "${rel}" ]; then continue; fi
    case "${rel}" in
      .opencode/agents/*.md)
        if [ ! -f "${SCRIPT_DIR}/agents/$(basename "${rel}")" ]; then
          rm -f "${TARGET}/${rel}"
          echo "  清理 ${rel}（源中已不存在）"
        fi
        ;;
      .opencode/skills/*/*)
        rest="${rel#.opencode/skills/}"
        name="${rest%%/*}"
        file="${rest#*/}"
        if [ ! -f "${SCRIPT_DIR}/skills/${name}/${file}" ]; then
          rm -f "${TARGET}/${rel}"
          rmdir "$(dirname "${TARGET}/${rel}")" 2>/dev/null || true
          rmdir "${TARGET}/.opencode/skills/${name}" 2>/dev/null || true
          echo "  清理 ${rel}（源中已不存在）"
        fi
        ;;
      .opencode/workflow.md)
        if [ ! -f "${SCRIPT_DIR}/workflow.md" ]; then
          rm -f "${TARGET}/${rel}"
          echo "  清理 ${rel}（源中已不存在）"
        fi
        ;;
      .opencode/agents-guide.md)
        if [ ! -f "${SCRIPT_DIR}/agents-guide.md" ]; then
          rm -f "${TARGET}/${rel}"
          echo "  清理 ${rel}（源中已不存在）"
        fi
        ;;
      work/template/*.md)
        if [ ! -f "${SCRIPT_DIR}/work/template/$(basename "${rel}")" ]; then
          rm -f "${TARGET}/${rel}"
          echo "  清理 ${rel}（源中已不存在）"
        fi
        ;;
      work/README.md)
        if [ ! -f "${SCRIPT_DIR}/work/README.md" ]; then
          rm -f "${TARGET}/${rel}"
          echo "  清理 ${rel}（源中已不存在）"
        fi
        ;;
    esac
  done < "${MANIFEST}"
fi

# ------------------------------------------------------------
# 3. .opencode/workflow.md、agents、agents-guide
# ------------------------------------------------------------
if [ -f "${SCRIPT_DIR}/workflow.md" ]; then
  cp "${SCRIPT_DIR}/workflow.md" "${OPENCODE_DIR}/workflow.md"
  echo "  复制 .opencode/workflow.md（工作流约束）"
fi

mkdir -p "${OPENCODE_DIR}/agents"
IMAGE_READER_MD="${OPENCODE_DIR}/agents/image-reader.md"

# 写入/替换 image-reader frontmatter 的 model 字段
write_image_reader_model() {
  python3 - "$1" "$2" << 'PYEOF' 2>/dev/null || true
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
}

# 目标项目已有 model：非交互覆盖时保留，避免丢失视觉模型配置
EXISTING_IMAGE_READER_MODEL=""
if [ -f "${IMAGE_READER_MD}" ]; then
  EXISTING_IMAGE_READER_MODEL="$(awk -F': *' '/^model:/{print $2; exit}' "${IMAGE_READER_MD}" | tr -d '\r')"
fi

for f in "${SCRIPT_DIR}/agents/"*.md; do
  [ -f "$f" ] || continue
  cp "$f" "${OPENCODE_DIR}/agents/"
  echo "  复制 agents/$(basename "$f")"
done

# image-reader 视觉模型配置（交互式；从全局配置读取 V2 providers / V1 provider）
if [ "${INTERACTIVE}" != "1" ]; then
  if [ -n "${EXISTING_IMAGE_READER_MODEL}" ]; then
    write_image_reader_model "${IMAGE_READER_MD}" "${EXISTING_IMAGE_READER_MODEL}"
    echo "  image-reader 保留已有模型配置（${EXISTING_IMAGE_READER_MODEL}）"
  else
    echo "  image-reader 模型配置跳过（非交互模式，继承 primary 模型）"
  fi
else
  GLOBAL_CFG=""
  for cfg in ~/.config/opencode/opencode.json ~/.config/opencode/opencode.jsonc; do
    if [ -f "$cfg" ]; then
      GLOBAL_CFG="$cfg"
      break
    fi
  done

  MODELS=""
  if [ -n "${GLOBAL_CFG}" ]; then
    MODELS=$(python3 - "${GLOBAL_CFG}" << 'PYEOF' 2>/dev/null || true
import json, sys

raw = open(sys.argv[1]).read()

def strip_jsonc(s):
    out = []
    i = 0
    in_str = False
    esc = False
    while i < len(s):
        c = s[i]
        if in_str:
            out.append(c)
            if esc:
                esc = False
            elif c == '\\':
                esc = True
            elif c == '"':
                in_str = False
            i += 1
            continue
        if c == '"':
            in_str = True
            out.append(c)
            i += 1
            continue
        if c == '/' and i + 1 < len(s):
            if s[i + 1] == '/':
                while i < len(s) and s[i] != '\n':
                    i += 1
                continue
            if s[i + 1] == '*':
                i += 2
                while i + 1 < len(s) and not (s[i] == '*' and s[i + 1] == '/'):
                    i += 1
                i += 2
                continue
        out.append(c)
        i += 1
    return ''.join(out)

try:
    cfg = json.loads(raw)
except json.JSONDecodeError:
    cfg = json.loads(strip_jsonc(raw))

out = []
for k in ('model', 'small_model'):
    v = cfg.get(k)
    if isinstance(v, str) and v:
        out.append((v, v, 0))

# V2 用 providers，V1 用 provider；两者都读，兼容过渡期配置
for key in ('providers', 'provider'):
    for pid, pcfg in (cfg.get(key) or {}).items():
        for mid, m in ((pcfg or {}).get('models') or {}).items():
            m = m or {}
            name = m.get('name') or mid
            caps = (m.get('capabilities') or {})
            mods = (m.get('modalities') or {})
            inputs = caps.get('input') or mods.get('input') or []
            out.append((f'{pid}/{mid}', name, 1 if 'image' in inputs else 0))

seen = set()
for i, n, v in out:
    if i in seen:
        continue
    seen.add(i)
    print(f'{i}\t{n}\t{v}')
PYEOF
)
  fi

  echo ""
  echo "==> image-reader 视觉模型配置"
  if [ -n "${MODELS}" ]; then
    MODEL_IDS=()
    i=0
    while IFS=$'\t' read -r id name vis; do
      if [ -z "$id" ]; then continue; fi
      MODEL_IDS+=("$id")
      i=$((i+1))
      if [ "$vis" = "1" ]; then
        tag="  [视觉]"
      else
        tag=""
      fi
      printf "  [%d] %-42s %s%s\n" "$i" "$id" "$name" "$tag"
    done <<< "${MODELS}"
    echo "  （输入序号选择，建议选 [视觉] 标注的；留空=跳过，继承 primary 模型）"
    read -p "  选择: " sel </dev/tty || true
    if [ -n "$sel" ]; then
      case "$sel" in
        *[!0-9]*) echo "  忽略无效输入: $sel" ;;
        *)
          if [ "$sel" -ge 1 ] 2>/dev/null && [ "$sel" -le "${#MODEL_IDS[@]}" ] 2>/dev/null; then
            CHOSEN_MODEL="${MODEL_IDS[$((sel-1))]}"
            write_image_reader_model "${IMAGE_READER_MD}" "${CHOSEN_MODEL}"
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
    echo "  未读取到全局配置中的模型（~/.config/opencode/opencode.json(c)）"
    echo "  跳过——image-reader 将继承 primary 模型（需该模型支持视觉，否则手动配置 model）"
  fi
fi

if [ -f "${SCRIPT_DIR}/agents-guide.md" ]; then
  cp "${SCRIPT_DIR}/agents-guide.md" "${OPENCODE_DIR}/"
  echo "  复制 agents-guide.md"
fi

# ------------------------------------------------------------
# 4. Skills（交互式选择；非交互安装全部）
# ------------------------------------------------------------
mkdir -p "${OPENCODE_DIR}/skills"

SKILL_NAMES=()
SKILL_SUMMARIES=()
SKILL_SCOPES=()
for d in "${SCRIPT_DIR}/skills/"*/; do
  [ -d "$d" ] || continue
  name="$(basename "$d")"
  summary="$(awk -F'"' '/^description:/{print $2; exit}' "${d}SKILL.md" 2>/dev/null | awk -F'。' '{print $1}')"
  if [ -z "$summary" ]; then summary="(无描述)"; fi
  # metadata.scope: core = 每个 plan 必须声明（强制安装）；domain = 按需（默认）
  scope="$(awk -F': *' '/^  scope:/{print $2; exit}' "${d}SKILL.md" 2>/dev/null | tr -d ' \r')"
  if [ -z "$scope" ]; then scope="domain"; fi
  SKILL_NAMES+=("$name")
  SKILL_SUMMARIES+=("$summary")
  SKILL_SCOPES+=("$scope")
done

SELECTED_STR=""
if [ "${INTERACTIVE}" != "1" ] || [ ${#SKILL_NAMES[@]} -eq 0 ]; then
  for name in "${SKILL_NAMES[@]}"; do SELECTED_STR="${SELECTED_STR} ${name}"; done
else
  echo ""
  echo "==> 选择要安装的 Skills"
  echo "  （输入序号，逗号或空格分隔，如 1,3,5；留空=全部安装）"
  n=${#SKILL_NAMES[@]}
  for i in "${!SKILL_NAMES[@]}"; do
    marker=""
    if [ "${SKILL_SCOPES[$i]}" = "core" ]; then marker="[必须]"; fi
    printf "  [%d] %-22s %-8s %s\n" "$((i+1))" "${SKILL_NAMES[$i]}" "$marker" "${SKILL_SUMMARIES[$i]}"
  done
  read -p "  选择: " selection </dev/tty || true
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

# 基础规范 skill（SKILL.md metadata.scope: core）强制安装：plan 只声明本次需要的 skill，但 core 是每条实施的底线
for i in "${!SKILL_NAMES[@]}"; do
  [ "${SKILL_SCOPES[$i]}" = "core" ] || continue
  mandatory="${SKILL_NAMES[$i]}"
  case "${SELECTED_STR}" in
    *" ${mandatory} "*) ;;
    *)
      SELECTED_STR="${SELECTED_STR}${mandatory} "
      echo "  强制安装 skills/${mandatory}（scope: core，必装）"
      ;;
  esac
done

# 只安装选中的 skill；未选中的保留不动
for i in "${!SKILL_NAMES[@]}"; do
  name="${SKILL_NAMES[$i]}"
  case "${SELECTED_STR}" in
    *" ${name} "*)
      src="${SCRIPT_DIR}/skills/${name}"
      dst="${OPENCODE_DIR}/skills/${name}"
      mkdir -p "${dst}"
      while IFS= read -r srcfile; do
        relfile="${srcfile#${src}/}"
        mkdir -p "$(dirname "${dst}/${relfile}")"
        cp "${srcfile}" "${dst}/${relfile}"
        echo "  复制 skills/${name}/${relfile}"
      done < <(find "${src}" -type f ! -path "*/tests/*" ! -name ".DS_Store" | sort)
      ;;
  esac
done

# ------------------------------------------------------------
# 5. work/template、work/README.md
# ------------------------------------------------------------
mkdir -p "${TARGET}/work/template"
for f in "${SCRIPT_DIR}/work/template/"*.md; do
  [ -f "$f" ] || continue
  cp "$f" "${TARGET}/work/template/"
  echo "  复制 work/template/$(basename "$f")"
done

if [ -f "${SCRIPT_DIR}/work/README.md" ]; then
  cp "${SCRIPT_DIR}/work/README.md" "${TARGET}/work/README.md"
  echo "  复制 work/README.md（工作目录说明）"
fi

# ------------------------------------------------------------
# 5.5 流程门禁脚本（Scripts/check_handoff.sh）与摩擦日志模板
# ------------------------------------------------------------
if [ -f "${SCRIPT_DIR}/scripts/check_handoff.sh" ]; then
  mkdir -p "${TARGET}/Scripts"
  cp "${SCRIPT_DIR}/scripts/check_handoff.sh" "${TARGET}/Scripts/check_handoff.sh"
  chmod +x "${TARGET}/Scripts/check_handoff.sh"
  echo "  复制 Scripts/check_handoff.sh（plan 交接门禁：coder|reviewer|release）"
fi

# friction-log 是运行时数据（会持续追加）：仅首次创建，更新安装不覆盖
if [ -f "${SCRIPT_DIR}/friction-log.md" ]; then
  if [ ! -f "${OPENCODE_DIR}/friction-log.md" ]; then
    cp "${SCRIPT_DIR}/friction-log.md" "${OPENCODE_DIR}/friction-log.md"
    echo "  创建 .opencode/friction-log.md（规则摩擦日志，首次安装；后续更新不覆盖）"
  fi
fi

# ------------------------------------------------------------
# 6. .gitignore（tmp/ 与个人 PROFILE.md）
# ------------------------------------------------------------
GITIGNORE="${TARGET}/.gitignore"
ensure_ignore() {
  pattern="$1"
  comment="$2"
  if [ -f "${GITIGNORE}" ] && grep -qxF "${pattern}" "${GITIGNORE}"; then
    return 0
  fi
  if [ ! -f "${GITIGNORE}" ] || [ ! -s "${GITIGNORE}" ]; then
    printf '# %s\n%s\n' "${comment}" "${pattern}" >> "${GITIGNORE}"
  else
    printf '\n# %s\n%s\n' "${comment}" "${pattern}" >> "${GITIGNORE}"
  fi
  echo "  .gitignore 追加 ${pattern}"
}

ensure_ignore "tmp/" "opencode 临时文件目录（截图/素材等，与 work/ 结构化文档无关）"
ensure_ignore "PROFILE.md" "个人配置（init.sh 生成，不随团队共享）"
ensure_ignore "opencode.json*.bak" "init.sh 改写配置前的备份"

# ------------------------------------------------------------
# 7. 清理旧版分散模板目录（plans/template、reviews/template）
# ------------------------------------------------------------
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

# ------------------------------------------------------------
# 8. PROFILE.md（个人文件；非交互时生成占位）
# ------------------------------------------------------------
if [ ! -f "${TARGET}/PROFILE.md" ]; then
  if [ "${INTERACTIVE}" = "1" ]; then
    echo ""
    echo "==> 配置个人信息"
    read -p "  你的名字（如：小明）: " PROFILE_NAME </dev/tty || true
    read -p "  你的称呼（如：明哥）: " PROFILE_NICKNAME </dev/tty || true
  else
    PROFILE_NAME="开发者"
    PROFILE_NICKNAME="开发者"
    echo ""
    echo "==> 非交互模式：生成 PROFILE.md 占位（请后续填写名字/称呼）"
  fi
  if [ -z "${PROFILE_NAME}" ]; then PROFILE_NAME="开发者"; fi
  if [ -z "${PROFILE_NICKNAME}" ]; then PROFILE_NICKNAME="${PROFILE_NAME}"; fi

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

if [ -d "${TARGET}/.git" ] && command -v git >/dev/null 2>&1; then
  if git -C "${TARGET}" ls-files --error-unmatch PROFILE.md >/dev/null 2>&1; then
    echo "  提示: PROFILE.md 已被 git 跟踪，建议执行 git rm --cached PROFILE.md"
  fi
fi

# ------------------------------------------------------------
# 9. MEMORY.md（团队经验库；仅当不存在时创建）
# ------------------------------------------------------------
if [ ! -f "${TARGET}/MEMORY.md" ] && [ -f "${SCRIPT_DIR}/MEMORY.example.md" ]; then
  cp "${SCRIPT_DIR}/MEMORY.example.md" "${TARGET}/MEMORY.md"
  echo "  生成 MEMORY.md（团队经验库，基于 MEMORY.example.md）"
elif [ -f "${TARGET}/MEMORY.md" ] && ! grep -q "## 项目版值" "${TARGET}/MEMORY.md"; then
  echo "  提示: MEMORY.md 缺少「项目版值」小节——skill 已改为从 MEMORY 读取 subsystem / 路由 / 网络等项目常量，请按 MEMORY.example.md 补充"
fi

# ------------------------------------------------------------
# 10. 写入 manifest（记录本次分发的文件，供下次安全清理）
# ------------------------------------------------------------
: > "${MANIFEST_NEW}"
add_manifest() {
  printf '%s\n' "$1" >> "${MANIFEST_NEW}"
}

for f in "${SCRIPT_DIR}/agents/"*.md; do
  if [ ! -f "$f" ]; then continue; fi
  rel=".opencode/agents/$(basename "$f")"
  if [ -f "${TARGET}/${rel}" ]; then add_manifest "${rel}"; fi
done
if [ -f "${TARGET}/.opencode/workflow.md" ]; then add_manifest ".opencode/workflow.md"; fi
if [ -f "${TARGET}/.opencode/agents-guide.md" ]; then add_manifest ".opencode/agents-guide.md"; fi

for d in "${SCRIPT_DIR}/skills/"*/; do
  if [ ! -d "$d" ]; then continue; fi
  name="$(basename "$d")"
  while IFS= read -r srcfile; do
    relfile="${srcfile#${d}}"
    rel=".opencode/skills/${name}/${relfile}"
    if [ -f "${TARGET}/${rel}" ]; then add_manifest "${rel}"; fi
  done < <(find "$d" -type f ! -path "*/tests/*" ! -name ".DS_Store" | sort)
done

for f in "${SCRIPT_DIR}/work/template/"*.md; do
  if [ ! -f "$f" ]; then continue; fi
  rel="work/template/$(basename "$f")"
  if [ -f "${TARGET}/${rel}" ]; then add_manifest "${rel}"; fi
done
if [ -f "${TARGET}/work/README.md" ]; then add_manifest "work/README.md"; fi
if [ -f "${TARGET}/Scripts/check_handoff.sh" ]; then add_manifest "Scripts/check_handoff.sh"; fi
# 注：.opencode/friction-log.md 是运行时摩擦数据，不进 manifest——安全清理不得删除

sort -u "${MANIFEST_NEW}" -o "${MANIFEST_NEW}"
mv "${MANIFEST_NEW}" "${MANIFEST}"

# 清理临时克隆
if [ -n "${CLEANUP}" ]; then
  rm -rf "${SCRIPT_DIR}"
fi

echo "==> 完成"
echo ""
echo "后续步骤:"
echo "  1. 确保 .opencode/、AGENTS.md、MEMORY.md 已加入 git（PROFILE.md 已被 gitignore）"
echo "  2. 在项目 AGENTS.md 登记门禁脚本：Scripts/check_handoff.sh <plan.md> <coder|reviewer|release>（用法见脚本头注释）"
echo "  3. 运行 opencode 开始使用"
