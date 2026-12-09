"""Add or remove the kit's hook entries in a Claude Code settings.json.

usage: hooks.py add|remove|check <settings.json> <hook_dir>

- add    : merge the entries in (idempotent; existing hooks are untouched)
- remove : drop only entries whose command points into <hook_dir>
- check  : exit 0 if every kit hook is registered, 1 otherwise
"""
import json, os, sys

def entries(hook_dir):
    cmd = lambda name: f'bash "{hook_dir}/{name}"'
    return [
        ("PreToolUse", "Bash", {"type": "command", "command": cmd("dangerous-command-guard.sh"), "timeout": 5}),
        ("PreToolUse", "Workflow|Agent", {"type": "command", "command": cmd("build-gate.sh"), "timeout": 30}),
        ("PreToolUse", "Workflow|Agent", {"type": "command", "command": cmd("spend-warn.sh"), "timeout": 10}),
        ("Stop", None, {"type": "command", "command": cmd("session-log.sh"), "timeout": 5, "async": True}),
    ]

def load(path):
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as f:
        text = f.read().strip()
    return json.loads(text) if text else {}

def main():
    action, path, hook_dir = sys.argv[1], sys.argv[2], sys.argv[3].rstrip("/")
    cfg = load(path)
    hooks = cfg.setdefault("hooks", {})
    if action == "check":
        have = {h.get("command") for groups in hooks.values() for g in groups for h in g.get("hooks", [])}
        missing = [h["command"] for _, _, h in entries(hook_dir) if h["command"] not in have]
        for m in missing:
            print("missing hook:", m)
        sys.exit(1 if missing else 0)
    if action == "add":
        for event, matcher, hook in entries(hook_dir):
            groups = hooks.setdefault(event, [])
            if any(h.get("command") == hook["command"] for g in groups for h in g.get("hooks", [])):
                continue
            group = next((g for g in groups if g.get("matcher") == matcher), None)
            if group is None:
                group = {"hooks": []}
                if matcher:
                    group["matcher"] = matcher
                groups.append(group)
            group["hooks"].append(hook)
    elif action == "remove":
        for event in list(hooks):
            for g in hooks[event]:
                g["hooks"] = [h for h in g.get("hooks", []) if hook_dir not in h.get("command", "")]
            hooks[event] = [g for g in hooks[event] if g["hooks"]]
            if not hooks[event]:
                del hooks[event]
        if not hooks:
            del cfg["hooks"]
    else:
        sys.exit("unknown action " + action)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2)
        f.write("\n")

if __name__ == "__main__":
    main()
