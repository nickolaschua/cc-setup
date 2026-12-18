"""fake_gh.py: a tiny stand-in for the GitHub CLI, for offline, deterministic tests.

Implements only the `gh` commands ticket.sh uses, backed by a JSON file at $FAKE_GH_DB.
Comment ids only ever go up, like GitHub's, which the claim race depends on.
FAKE_GH_FAIL=1 makes every call fail (simulates no network / not logged in).
"""
import json, os, sys, time

DB = os.environ["FAKE_GH_DB"]
LOCK = DB + ".lock"
URL = "https://github.com/acme/app/issues/"

def lock():
    for _ in range(600):
        try:
            os.mkdir(LOCK); return
        except FileExistsError:
            time.sleep(0.01)
    sys.exit("fake gh: lock timeout")

def unlock():
    try: os.rmdir(LOCK)
    except OSError: pass

def load():
    if not os.path.exists(DB):
        return {"next": 1, "next_comment": 1000, "issues": []}
    with open(DB, encoding="utf-8") as f:
        return json.load(f)

def save(db):
    with open(DB, "w", encoding="utf-8") as f:
        json.dump(db, f, indent=1)

def opt(args, name, default=None):
    return args[args.index(name) + 1] if name in args else default

def opts(args, name):
    return [args[i + 1] for i, a in enumerate(args) if a == name]

def view(issue, fields):
    full = {
        "number": issue["number"], "title": issue["title"], "body": issue["body"],
        "state": issue["state"], "url": URL + str(issue["number"]),
        "labels": [{"name": l} for l in issue["labels"]],
        "assignees": [{"login": a} for a in issue["assignees"]],
        "comments": [{"body": c["body"], "author": {"login": c["author"]},
                      "url": f"{URL}{issue['number']}#issuecomment-{c['id']}"} for c in issue["comments"]],
    }
    return {k: full[k] for k in fields.split(",")}

def find(db, n):
    for i in db["issues"]:
        if i["number"] == int(n):
            return i
    sys.exit(f"fake gh: no issue {n}")

def main():
    a = sys.argv[1:]
    if os.environ.get("FAKE_GH_FAIL") == "1":
        sys.exit("fake gh: could not connect to api.github.com")
    if a[:2] == ["auth", "status"]:
        return print("Logged in to github.com as tester")
    if a[:2] == ["label", "create"]:
        return
    if a[:2] == ["repo", "view"]:
        return print(json.dumps({"nameWithOwner": "acme/app"}))
    lock()
    try:
        db = load()
        cmd = a[:2]
        if cmd == ["issue", "list"]:
            want = opts(a, "--label"); state = opt(a, "--state", "open")
            out = [view(i, opt(a, "--json")) for i in db["issues"]
                   if all(l in i["labels"] for l in want) and (state == "all" or i["state"].lower() == state)]
            print(json.dumps(out))
        elif cmd == ["issue", "view"]:
            print(json.dumps(view(find(db, a[2]), opt(a, "--json"))))
        elif cmd == ["issue", "create"]:
            with open(opt(a, "--body-file"), encoding="utf-8") as f:
                body = f.read()
            n = db["next"]; db["next"] += 1
            db["issues"].append({"number": n, "title": opt(a, "--title"), "body": body, "state": "OPEN",
                                 "labels": opts(a, "--label"), "assignees": [], "comments": [], "blockedBy": []})
            print(URL + str(n))
        elif cmd == ["issue", "comment"]:
            i = find(db, a[2]); db["next_comment"] += 1
            i["comments"].append({"id": db["next_comment"], "body": opt(a, "--body"),
                                  "author": os.environ.get("FAKE_GH_USER", "tester")})
        elif cmd == ["issue", "close"]:
            find(db, a[2])["state"] = "CLOSED"
        elif cmd == ["issue", "edit"]:
            i = find(db, a[2])
            i["labels"] += [l for l in opts(a, "--add-label") if l not in i["labels"]]
            i["labels"] = [l for l in i["labels"] if l not in opts(a, "--remove-label")]
            for who in opts(a, "--add-assignee"):
                who = os.environ.get("FAKE_GH_USER", "tester") if who == "@me" else who
                if who not in i["assignees"]: i["assignees"].append(who)
            i["assignees"] = [x for x in i["assignees"] if x not in opts(a, "--remove-assignee")]
            i["blockedBy"] += [int(b) for b in opts(a, "--add-blocked-by")]
            if "--body-file" in a:
                with open(opt(a, "--body-file"), encoding="utf-8") as f:
                    i["body"] = f.read()
        else:
            sys.exit("fake gh: unsupported command: " + " ".join(a))
        save(db)
    finally:
        unlock()

main()
