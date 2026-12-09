#!/usr/bin/env python3
"""stats_sessions.py — 按任务聚合会话数据（零人工）。

读取 OpenCode 本地服务的会话列表，按 parentID 把会话组成任务树，
聚合每个根任务（主会话）及其子代理的调用数 / tokens / 耗时 / 模型。

用法：
    ./Scripts/stats_sessions.py [--since YYYY-MM-DD] [--dir 路径] [--all] [--limit N] [--top N] [--json]

说明：
    - 只读会话元数据（时间 / tokens / 模型 / 子代理关系），不读消息内容。
    - --limit 是向服务拉取的会话条数（默认 300）；超出窗口的旧任务不会出现。
    - cost 字段对无定价的 provider 为 0，排查成本以 tokens 为准。
"""

import argparse
import json
import os
import subprocess
import sys
from datetime import datetime


def fmt_time(ms):
    if not ms:
        return "-"
    return datetime.fromtimestamp(ms / 1000).strftime("%Y-%m-%d %H:%M")


def fmt_int(n):
    return f"{int(n or 0):,}"


def model_id(model):
    if not model:
        return "-"
    mid = "{provider}/{id}".format(
        provider=model.get("providerID", "?"), id=model.get("id", "?")
    )
    variant = model.get("variant")
    return "{mid}#{v}".format(mid=mid, v=variant) if variant else mid


def fetch_sessions(limit):
    try:
        proc = subprocess.run(
            ["opencode", "api", "get", "/api/session", "--param", "limit={n}".format(n=limit)],
            capture_output=True,
            text=True,
            timeout=120,
        )
    except FileNotFoundError:
        sys.exit("找不到 opencode 命令")
    except subprocess.TimeoutExpired:
        sys.exit("opencode api 超时（120s）")
    if proc.returncode != 0:
        sys.exit("opencode api 失败：{e}".format(e=(proc.stderr or proc.stdout).strip()[:300]))
    try:
        payload = json.loads(proc.stdout)
    except json.JSONDecodeError:
        sys.exit("opencode api 返回非 JSON（后台服务是否在运行？）")
    return payload.get("data") or []


def agent_id(session):
    agent = session.get("agent")
    if isinstance(agent, dict):
        agent = agent.get("id") or agent.get("name")
    return agent or "?"


def aggregate(root, children):
    """遍历根任务及其子孙会话，累加 tokens / 调用数 / 模型分布。"""
    stack = [root]
    sessions = 0
    subagents = 0
    tokens_in = tokens_out = tokens_reasoning = cache_read = 0
    agents = {}
    models = {}
    while stack:
        node = stack.pop()
        sessions += 1
        if node.get("parentID"):
            subagents += 1
        tokens = node.get("tokens") or {}
        cache = tokens.get("cache") or {}
        tokens_in += tokens.get("input") or 0
        tokens_out += tokens.get("output") or 0
        tokens_reasoning += tokens.get("reasoning") or 0
        cache_read += cache.get("read") or 0
        aid = agent_id(node)
        agents[aid] = agents.get(aid, 0) + 1
        mid = model_id(node.get("model"))
        models[mid] = models.get(mid, 0) + 1
        stack.extend(children.get(node.get("id"), []))

    time_info = root.get("time") or {}
    started = time_info.get("created") or 0
    ended = time_info.get("updated") or 0
    duration = (ended - started) / 60000 if started and ended and ended > started else 0
    return {
        "id": root.get("id"),
        "title": root.get("title") or "",
        "dir": ((root.get("location") or {}).get("directory") or ""),
        "created": started,
        "span_min": round(duration, 1),
        "sessions": sessions,
        "subagents": subagents,
        "tokens_in": tokens_in,
        "tokens_out": tokens_out,
        "tokens_reasoning": tokens_reasoning,
        "cache_read": cache_read,
        "agents": agents,
        "models": models,
    }


def main():
    parser = argparse.ArgumentParser(description="按任务聚合 OpenCode 会话数据")
    parser.add_argument("--dir", default=os.getcwd(), help="只统计该目录下的任务（默认当前目录）")
    parser.add_argument("--all", action="store_true", help="不按目录过滤，统计全部任务")
    parser.add_argument("--since", default=None, help="只看该日期之后创建的任务（YYYY-MM-DD）")
    parser.add_argument("--limit", type=int, default=300, help="向服务拉取的会话条数（默认 300）")
    parser.add_argument("--top", type=int, default=20, help="最多输出的任务数（默认 20）")
    parser.add_argument("--json", action="store_true", help="输出 JSON 而非 TSV")
    args = parser.parse_args()

    sessions = fetch_sessions(max(args.limit, 1))
    children = {}
    for s in sessions:
        children.setdefault(s.get("parentID"), []).append(s)

    since_ms = 0
    if args.since:
        try:
            since_ms = int(datetime.strptime(args.since, "%Y-%m-%d").timestamp() * 1000)
        except ValueError:
            sys.exit("--since 格式须为 YYYY-MM-DD")

    target_dir = os.path.realpath(args.dir)
    rows = []
    for s in sessions:
        if s.get("parentID"):
            continue
        dir_path = ((s.get("location") or {}).get("directory") or "")
        if not args.all and os.path.realpath(dir_path or ".") != target_dir:
            continue
        created = (s.get("time") or {}).get("created") or 0
        if created < since_ms:
            continue
        rows.append(aggregate(s, children))

    rows.sort(key=lambda r: r["created"], reverse=True)
    rows = rows[: max(args.top, 1)]

    if args.json:
        print(json.dumps(rows, ensure_ascii=False, indent=2))
        return

    header = [
        "created", "title", "span_min", "sessions", "subagents",
        "tokens_in", "tokens_out", "tokens_reasoning", "cache_read", "agents", "models",
    ]
    print("\t".join(header))
    for r in rows:
        agents = ",".join("{k}:{v}".format(k=k, v=v) for k, v in sorted(r["agents"].items()))
        models = ",".join("{k}:{v}".format(k=k, v=v) for k, v in sorted(r["models"].items()))
        print("\t".join([
            fmt_time(r["created"]),
            (r["title"] or "-").replace("\t", " "),
            str(r["span_min"]),
            str(r["sessions"]),
            str(r["subagents"]),
            fmt_int(r["tokens_in"]),
            fmt_int(r["tokens_out"]),
            fmt_int(r["tokens_reasoning"]),
            fmt_int(r["cache_read"]),
            agents or "-",
            models or "-",
        ]))

    if not rows:
        print("# 无匹配任务（检查 --dir / --since / --limit）", file=sys.stderr)


if __name__ == "__main__":
    main()
