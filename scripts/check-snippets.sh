#!/bin/bash
# 第 2 层：Skill 代码块语法检查
# 抽取 SKILL.md / references/*.md 中的 ```swift 代码块，用 swiftc 做语法检查。
#
# 标记（写在代码块上一行）：
#   <!-- snippet: skip -->       跳过该块（伪代码 / 片段 / 依赖项目类型）
#   <!-- snippet: typecheck -->  执行 swiftc -typecheck（块内必须自带 import 且类型完整）
#
# 用法: bash scripts/check-snippets.sh

set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"

if ! command -v swiftc >/dev/null 2>&1; then
  echo "SKIP: 未找到 swiftc，跳过代码块检查"
  exit 0
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

python3 - "$REPO_DIR" "$TMP_DIR" <<'PYEOF'
import glob, os, re, subprocess, sys

repo, tmp = sys.argv[1], sys.argv[2]
files = sorted(glob.glob(os.path.join(repo, "skills", "*", "SKILL.md")))
files += sorted(glob.glob(os.path.join(repo, "skills", "*", "references", "*.md")))

errors = 0
checked = 0
skipped = 0

for path in files:
    lines = open(path, encoding="utf-8").read().splitlines()
    rel = os.path.relpath(path, repo)
    i = 0
    while i < len(lines):
        line = lines[i]
        m = re.match(r"^\s*```swift\s*$", line)
        if not m:
            i += 1
            continue

        marker = lines[i - 1] if i > 0 else ""
        start = i + 2  # 1-based 行号（代码首行）
        i += 1
        buf = []
        while i < len(lines) and not re.match(r"^\s*```\s*$", lines[i]):
            buf.append(lines[i])
            i += 1
        i += 1  # 跳过结束 fence

        code = "\n".join(buf) + "\n"
        if "snippet: skip" in marker:
            skipped += 1
            continue
        # 未显式标 typecheck 时，含占位符的块默认跳过
        if "snippet: typecheck" not in marker:
            if ("{{" in code or "…" in code
                    or re.search(r"^\s*\.\.\.\s*$", code, re.M)
                    or re.search(r"\{\s*\.\.\.\s*\}", code)):
                skipped += 1
                continue

        safe = re.sub(r"[^A-Za-z0-9_.-]+", "_", rel)
        out = os.path.join(tmp, f"{safe}_{start}.swift")
        with open(out, "w", encoding="utf-8") as f:
            f.write(code)

        mode = "-typecheck" if "snippet: typecheck" in marker else "-parse"
        proc = subprocess.run(["swiftc", mode, out], capture_output=True, text=True)
        checked += 1
        if proc.returncode != 0:
            errors += 1
            print(f"FAIL {rel}:{start}  ({mode})")
            detail = (proc.stderr or proc.stdout).strip().splitlines()
            for d in detail[:6]:
                print(f"     {d}")
        else:
            print(f"PASS {rel}:{start}  ({mode})")

print(f"\n代码块检查: {checked} 个通过检查, {skipped} 个跳过, {errors} 个失败")
sys.exit(1 if errors else 0)
PYEOF
rc=$?
echo "----------------------------------------"
if [ $rc -eq 0 ]; then
  echo "代码块检查通过"
else
  echo "代码块检查未通过"
fi
exit $rc
