#!/usr/bin/env python3
"""Map and checks for the 2026-12 board rename (spec 010). Follow 2026-12-rename.md.

A shell script can't reach the board: the session reads and writes it with the
artifact database tools, and this script works only on the files it saves.

Board file (a backup, a fresh read, an "after" read):
    {"slug", "takenAt", "collections": {"<name>": [{"id", "version", "data"}]}}

Subcommands (exit 0 = ok, 1 = stopped or failed, 2 = bad input):
    assemble <dump-dir> --index I --slug S --out F   build a board file from tool dumps
    check-backup <tmp> <fresh> [--singles D]  compare a backup with a fresh read
    check-backup <tmp> <fresh> --list-long    list documents that need a single read
    check-ready <backup-dir> <slug> --cleared-at T   pick the backup step 2 uses
    check-declaration <declaration> <rules>   stop if the page declares collections
    map <board> [--out F]                     the board as it will look renamed
    unmap <backup> <current> [--out F]        the current board back in old names
    rename-plan <backup> <current> --out F    step 2 and 3 writes, in batches
    verify <backup> <after>                   the six checks
    verify --after-release <after>            checks (1), (5), (6) only
    restore-plan <backup> <current> --out F   the restore plan (built once)
    restore-ops <plan> <current> --out F      the next restore writes, from the plan
    check-restore <backup> <after> [--plan F] the restored board matches the backup
"""
import argparse
import copy
import datetime
import glob
import json
import os
import re
import sys

MOVED = {
    "realms": "projects",
    "sagas": "epics",
    "quests": "tickets",
    "dumps": "inbox",
    "forge": "pullRequests",
    "campfires": "catchups",
}
UNMOVED = {v: k for k, v in MOVED.items()}
IN_PLACE = ("asks", "owl", "people")
KNOWN = set(MOVED) | set(UNMOVED) | set(IN_PLACE)

STATUS = {"rumour": "backlog", "planning": "todo", "onquest": "in_progress",
          "done": "done", "abandoned": "wont_do"}
KIND = {"realm": "project", "saga": "epic", "quest": "ticket"}
UNKIND = {v: k for k, v in KIND.items()}
RENAMES = {
    "sagas": {"realmId": "projectId", "trail": "stageHistory"},
    "quests": {"realmId": "projectId", "sagaId": "epicId",
               "heroIds": "assigneeIds", "scrolls": "docs"},
    "forge": {"realmIds": "projectIds"},
    "people": {"heroName": "displayName"},
    "owl-focus": {"questId": "ticketId", "sagaId": "epicId"},
}
OLD_STATUS_WORDS = {"rumour", "planning", "onquest", "ready", "abandoned"}
OLD_FIELD_NAMES = {"realmId", "realmIds", "sagaId", "questId", "heroIds",
                   "heroName", "scrolls", "trail"}
OLD_WORDS = OLD_STATUS_WORDS | set(KIND)

BATCH_SIZE = 50
LONG_TEXT = 500


# ---------- files ----------

def load(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(path, obj):
    tmp = path + ".part"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(obj, f, ensure_ascii=False, indent=1, sort_keys=True)
        f.write("\n")
    os.replace(tmp, path)


def canon(data):
    return json.dumps(data, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def nbytes(data):
    return len(canon(data).encode("utf-8"))


def docs(board, name):
    return board.get("collections", {}).get(name, [])


def by_id(board, name):
    return {d["id"]: d for d in docs(board, name)}


def parse_time(s):
    t = datetime.datetime.fromisoformat(s.replace("Z", "+00:00"))
    if t.tzinfo is None:
        t = t.replace(tzinfo=datetime.timezone.utc)
    return t




# ---------- map and unmap ----------

def ready_by_pr(pr):
    state = (pr or {}).get("state") if isinstance(pr, dict) else None
    if state == "merged":
        return "ready_to_release"
    if state == "open":
        return "in_progress"
    return "todo"


def map_status(value, pr):
    if value == "ready":
        return ready_by_pr(pr)
    return STATUS.get(value, value)


def rename_fields(obj, renames):
    return {renames.get(k, k): v for k, v in obj.items()}


def map_kind_list(value):
    """asks.blocks / owl stale: a list of links or a single link."""
    def one(x):
        if isinstance(x, dict) and x.get("kind") in KIND:
            x = dict(x, kind=KIND[x["kind"]])
        return x
    if isinstance(value, list):
        return [one(x) for x in value]
    return one(value)


def map_doc(collection, doc_id, data, quests=None):
    """Old collection + data -> (new collection, new data). quests: backup tickets by id."""
    data = copy.deepcopy(data)
    target = MOVED.get(collection, collection)
    if collection == "quests":
        pr = data.get("pr")
        old_state = data.get("state")
        if "state" in data:
            data["state"] = map_status(old_state, pr)
            if old_state == "ready" and data["state"] == "todo":
                data["readyFor"] = "build"
        mb = data.get("movedBy")
        if isinstance(mb, dict):
            for k in ("from", "to"):
                if k in mb:
                    mb[k] = map_status(mb[k], pr)
        data = rename_fields(data, RENAMES["quests"])
    elif collection in ("sagas", "people"):
        data = rename_fields(data, RENAMES[collection])
    elif collection == "forge":
        data = rename_fields(data, RENAMES["forge"])
        for k in ("open", "merged"):
            if isinstance(data.get(k), list):
                data[k] = [rename_fields(e, {"questId": "ticketId"}) if isinstance(e, dict) else e
                           for e in data[k]]
    elif collection == "asks":
        if "blocks" in data:
            data["blocks"] = map_kind_list(data["blocks"])
    elif collection == "owl":
        if doc_id.startswith("focus"):
            data = rename_fields(data, RENAMES["owl-focus"])
        if "stale" in data:
            data["stale"] = map_kind_list(data["stale"])
        if isinstance(data.get("finishFirst"), list):
            out = []
            for e in data["finishFirst"]:
                if isinstance(e, dict) and "state" in e:
                    e = dict(e, state=map_status(e["state"], finish_first_pr(e, quests)))
                out.append(e)
            data["finishFirst"] = out
    return target, data


def finish_first_pr(entry, quests):
    if isinstance(entry.get("pr"), dict):
        return entry["pr"]
    for key in ("id", "questId", "ticketId"):
        q = (quests or {}).get(entry.get(key))
        if q:
            return q["data"].get("pr")
    return None


def unmap_status(value, hint):
    """New status -> old. hint: the backup's old value for the same field, if any."""
    if value == "todo":
        return "ready" if hint == "ready" else "planning"
    if value == "in_progress":
        return "ready" if hint == "ready" else "onquest"
    rev = {"backlog": "rumour", "ready_to_release": "ready", "done": "done",
           "wont_do": "abandoned"}
    return rev.get(value, value)


def unmap_doc(collection, doc_id, data, hint=None):
    """New collection + data -> (old collection, old data). hint: the backup's old data."""
    data = copy.deepcopy(data)
    hint = hint or {}
    target = UNMOVED.get(collection, collection)
    if collection == "tickets":
        data = rename_fields(data, {v: k for k, v in RENAMES["quests"].items()})
        if "state" in data:
            new = data["state"]
            old = unmap_status(new, hint.get("state"))
            if new == "todo" and hint.get("state") == "ready" and data.get("readyFor") != "build":
                old = "planning"
            data["state"] = old
            if old == "ready" and new == "todo" and "readyFor" not in hint:
                data.pop("readyFor", None)
        mb, hmb = data.get("movedBy"), hint.get("movedBy") or {}
        if isinstance(mb, dict):
            for k in ("from", "to"):
                if k in mb:
                    mb[k] = unmap_status(mb[k], hmb.get(k) if isinstance(hmb, dict) else None)
    elif collection == "epics":
        data = rename_fields(data, {v: k for k, v in RENAMES["sagas"].items()})
    elif collection == "people":
        data = rename_fields(data, {v: k for k, v in RENAMES["people"].items()})
    elif collection == "pullRequests":
        data = rename_fields(data, {v: k for k, v in RENAMES["forge"].items()})
        for k in ("open", "merged"):
            if isinstance(data.get(k), list):
                data[k] = [rename_fields(e, {"ticketId": "questId"}) if isinstance(e, dict) else e
                           for e in data[k]]
    elif collection == "asks":
        if "blocks" in data:
            data["blocks"] = unmap_kind_list(data["blocks"])
    elif collection == "owl":
        if doc_id.startswith("focus"):
            data = rename_fields(data, {v: k for k, v in RENAMES["owl-focus"].items()})
        if "stale" in data:
            data["stale"] = unmap_kind_list(data["stale"])
        if isinstance(data.get("finishFirst"), list):
            hints = {}
            for e in hint.get("finishFirst") or []:
                if isinstance(e, dict):
                    hints[entry_key(e)] = e.get("state")
            out = []
            for e in data["finishFirst"]:
                if isinstance(e, dict) and "state" in e:
                    e = dict(e, state=unmap_status(e["state"], hints.get(entry_key(e))))
                out.append(e)
            data["finishFirst"] = out
    return target, data


def entry_key(e):
    for key in ("id", "ticketId", "questId"):
        if key in e:
            return e[key]
    return None


def unmap_kind_list(value):
    def one(x):
        if isinstance(x, dict) and x.get("kind") in UNKIND:
            x = dict(x, kind=UNKIND[x["kind"]])
        return x
    if isinstance(value, list):
        return [one(x) for x in value]
    return one(value)


def map_board(board):
    quests = by_id(board, "quests")
    out = {"slug": board.get("slug"), "takenAt": board.get("takenAt"), "collections": {}}
    for name, items in board.get("collections", {}).items():
        for d in items:
            target, data = map_doc(name, d["id"], d["data"], quests)
            out["collections"].setdefault(target, []).append(
                {"id": d["id"], "version": d.get("version"), "data": data})
    return out


# ---------- comparing ----------

def first_diff(a, b, path=""):
    """The first path where a and b differ, or None."""
    if isinstance(a, dict) and isinstance(b, dict):
        for k in sorted(set(a) | set(b)):
            p = path + "." + k if path else k
            if k not in a:
                return p, "(missing)", b[k]
            if k not in b:
                return p, a[k], "(missing)"
            d = first_diff(a[k], b[k], p)
            if d:
                return d
        return None
    if isinstance(a, list) and isinstance(b, list):
        for i in range(max(len(a), len(b))):
            p = "%s[%d]" % (path, i)
            if i >= len(a):
                return p, "(missing)", b[i]
            if i >= len(b):
                return p, a[i], "(missing)"
            d = first_diff(a[i], b[i], p)
            if d:
                return d
        return None
    if type(a) is not type(b) or a != b:
        return path or "(data)", a, b
    return None


def show(v):
    s = v if v in ("(missing)",) else json.dumps(v, ensure_ascii=False)
    return s if len(s) <= 60 else s[:57] + "..."


def has_long_text(v):
    if isinstance(v, str):
        return len(v) > LONG_TEXT
    if isinstance(v, dict):
        return any(has_long_text(x) for x in v.values())
    if isinstance(v, list):
        return any(has_long_text(x) for x in v)
    return False


def backup_failed(collection, expected, found):
    return "Backup check failed: %s %s vs %s. Nothing was renamed." % (collection, expected, found)


def check_backup(tmp, fresh, singles=None):
    """Returns a list of message lines; empty means the backup is good."""
    for name in tmp.get("collections", {}):
        if name not in KNOWN:
            return ["Stopped: collection %s isn't in the field map." % name]
    for name in UNMOVED:
        if docs(tmp, name):
            return ["Stopped: %s already has documents. Resume from step 2 with the original "
                    "backup and --cleared-at." % name]
    names = sorted(set(tmp.get("collections", {})) | set(fresh.get("collections", {})))
    for name in names:
        a, b = by_id(tmp, name), by_id(fresh, name)
        for doc_id in sorted(set(a) | set(b)):
            if doc_id not in a:
                return [backup_failed(name, "%s (missing)" % doc_id, "%s (present)" % doc_id)]
            if doc_id not in b:
                return [backup_failed(name, "%s (present)" % doc_id, "%s (missing)" % doc_id)]
            x, y = a[doc_id], b[doc_id]
            if x.get("version") != y.get("version"):
                return [backup_failed(name, "%s.version=%s" % (doc_id, x.get("version")),
                                      "%s.version=%s" % (doc_id, y.get("version")))]
            d = first_diff(x["data"], y["data"])
            if d:
                return [backup_failed(name, "%s.%s=%s" % (doc_id, d[0], show(d[1])),
                                      "%s.%s=%s" % (doc_id, d[0], show(d[2])))]
            if nbytes(x["data"]) != nbytes(y["data"]):
                return [backup_failed(name, "%s bytes=%d" % (doc_id, nbytes(x["data"])),
                                      "%s bytes=%d" % (doc_id, nbytes(y["data"])))]
            if has_long_text(x["data"]):
                path = os.path.join(singles or "", name, doc_id + ".json")
                if not singles or not os.path.exists(path):
                    return [backup_failed(name, "%s (long text)" % doc_id,
                                          "%s (no single read at %s)" % (doc_id, path))]
                d = first_diff(x["data"], load(path))
                if d:
                    return [backup_failed(name, "%s.%s=%s" % (doc_id, d[0], show(d[1])),
                                          "%s.%s=%s (single read)" % (doc_id, d[0], show(d[2])))]
    return []


# ---------- step 2 and 3 ----------

def batches(groups):
    """Pack groups of ops (kept together) into batches of at most BATCH_SIZE ops."""
    out, cur = [], []
    for g in groups:
        if cur and len(cur) + len(g) > BATCH_SIZE:
            out.append(cur)
            cur = []
        cur.extend(g)
    if cur:
        out.append(cur)
    return out


def merge_payload(current, target):
    """An update that turns current into target, touching only top-level fields that differ."""
    payload = {}
    for k in target:
        if k not in current or current[k] != target[k]:
            payload[k] = target[k]
    for k in current:
        if k not in target:
            payload[k] = {"__delete__": True}
    return payload


def rename_plan(backup, current):
    """Ops for step 2 (moved collections) and step 3 (in place), and the changed list."""
    quests = by_id(backup, "quests")
    changed, groups = [], []
    for old, new in MOVED.items():
        have_new = by_id(current, new)
        saved = by_id(backup, old)
        for d in docs(current, old):
            b = saved.get(d["id"])
            if b is None or canon(b["data"]) != canon(d["data"]):
                changed.append("%s/%s" % (old, d["id"]))
                continue
            group = []
            if d["id"] not in have_new:
                _, data = map_doc(old, d["id"], b["data"], quests)
                group.append({"op": "set", "collection": new, "doc_id": d["id"], "data": data})
            group.append({"op": "delete", "collection": old, "doc_id": d["id"],
                          "if_version": d["version"]})
            groups.append(group)
    in_place = []
    for name in IN_PLACE:
        for d in docs(current, name):
            _, target = map_doc(name, d["id"], d["data"], quests)
            if canon(target) == canon(d["data"]):
                continue
            in_place.append([{"op": "update", "collection": name, "doc_id": d["id"],
                              "data": merge_payload(d["data"], target),
                              "if_version": d["version"]}])
    return {"changed": changed, "rename": batches(groups), "inPlace": batches(in_place)}


# ---------- verify ----------

def walk(v, path=""):
    """Yield (path, key, value) for every dict entry at any depth."""
    if isinstance(v, dict):
        for k, x in v.items():
            yield path, k, x
            yield from walk(x, path + "." + k if path else k)
    elif isinstance(v, list):
        for i, x in enumerate(v):
            yield from walk(x, "%s[%d]" % (path, i))


def as_list(value):
    if value is None:
        return []
    return value if isinstance(value, list) else [value]


def refs(collection, data):
    """(field, target collection, id) for every Appendix id field in a document."""
    out = []

    def add(field, target, value):
        if value is not None:
            out.append((field, target, value))

    if collection in ("epics", "tickets"):
        add("projectId", "projects", data.get("projectId"))
    if collection == "tickets":
        add("epicId", "epics", data.get("epicId"))
    if collection == "pullRequests":
        for p in as_list(data.get("projectIds")):
            add("projectIds[]", "projects", p)
        for k in ("open", "merged"):
            for e in as_list(data.get(k)):
                if isinstance(e, dict):
                    add("%s[].ticketId" % k, "tickets", e.get("ticketId"))
    if collection == "owl":
        add("ticketId", "tickets", data.get("ticketId"))
        add("epicId", "epics", data.get("epicId"))
    if collection == "asks":
        blocks = data.get("blocks")
        for b in blocks if isinstance(blocks, list) else [blocks]:
            if isinstance(b, dict) and b.get("id") is not None:
                target = {"project": "projects", "epic": "epics", "ticket": "tickets"}.get(
                    b.get("kind"), "tickets")
                add("blocks.id", target, b.get("id"))
    if collection == "inbox":
        chip = data.get("chip")
        if isinstance(chip, dict):
            for o in as_list(chip.get("options")):
                add("chip.options[]", "tickets",
                    o.get("id", o.get("ticketId")) if isinstance(o, dict) else o)
    return out


def verify(backup, after, after_release=False):
    """Returns the list of failed checks; empty means passed."""
    fails = []
    # (1) the six moved collections are empty
    for old in MOVED:
        n = len(docs(after, old))
        if n:
            fails.append("(1) %s is not empty: %d documents" % (old, n))
    if not after_release:
        # (2) asks, owl, people counts equal the backup
        for name in IN_PLACE:
            a, b = len(docs(backup, name)), len(docs(after, name))
            if a != b:
                fails.append("(2) %s count %d vs backup %d" % (name, b, a))
        # (3) each new collection's count equals its old collection's backup count
        for old, new in MOVED.items():
            a, b = len(docs(backup, old)), len(docs(after, new))
            if a != b:
                fails.append("(3) %s count %d vs %s backup %d" % (new, b, old, a))
        # (4) every new document's data equals map(backup data)
        quests = by_id(backup, "quests")
        for old, new in MOVED.items():
            saved = by_id(backup, old)
            for d in docs(after, new):
                b = saved.get(d["id"])
                if b is None:
                    fails.append("(4) %s/%s is not in the backup" % (new, d["id"]))
                    continue
                _, want = map_doc(old, d["id"], b["data"], quests)
                diff = first_diff(want, d["data"])
                if diff:
                    fails.append("(4) %s/%s %s: %s vs %s" % (new, d["id"], diff[0],
                                                           show(diff[1]), show(diff[2])))
    # (5) every Appendix id field resolves (null allowed)
    ids = {name: set(by_id(after, name)) for name in after.get("collections", {})}
    for name in sorted(after.get("collections", {})):
        for d in docs(after, name):
            for field, target, value in refs(name, d["data"]):
                if value not in ids.get(target, set()):
                    fails.append("(5) %s/%s %s %s not found in %s" % (name, d["id"], field,
                                                                    value, target))
    # (6) no old word as a value of state, kind, movedBy.*, finishFirst[].state, nor a field name
    for name in sorted(after.get("collections", {})):
        for d in docs(after, name):
            for path, key, value in walk(d["data"]):
                where = "%s/%s %s" % (name, d["id"], (path + "." + key) if path else key)
                if key in OLD_FIELD_NAMES:
                    fails.append("(6) %s: old field name" % where)
                if key in ("state", "kind") and isinstance(value, str) and value in OLD_WORDS:
                    fails.append("(6) %s = %s" % (where, value))
                if key == "movedBy" and isinstance(value, dict):
                    for k, x in value.items():
                        if isinstance(x, str) and x in OLD_WORDS:
                            fails.append("(6) %s.%s = %s" % (where, k, x))
    return fails


# ---------- restore ----------

def restore_plan(backup, current):
    """Per document: its source, target collection, the data to write, and a snapshot of
    the document as it was when the plan was built. Built once, then reused."""
    quests = by_id(backup, "quests")
    entries, in_place = [], []
    for new, old in UNMOVED.items():
        saved = by_id(backup, old)
        for d in docs(current, new):
            b = saved.get(d["id"])
            if b is not None and canon(map_doc(old, d["id"], b["data"], quests)[1]) == canon(d["data"]):
                source, data = "backup", b["data"]
            else:
                source = "unmap(current)"
                data = unmap_doc(new, d["id"], d["data"], b["data"] if b else None)[1]
            entries.append({"id": d["id"], "source": source, "from": new, "to": old,
                            "data": data, "snapshot": d["data"]})
    for name in IN_PLACE:
        saved = by_id(backup, name)
        for d in docs(current, name):
            b = saved.get(d["id"])
            if b is not None and canon(map_doc(name, d["id"], b["data"], quests)[1]) == canon(d["data"]):
                source, data = "backup", b["data"]
            else:
                source = "unmap(current)"
                data = unmap_doc(name, d["id"], d["data"], b["data"] if b else None)[1]
            in_place.append({"id": d["id"], "source": source, "collection": name,
                             "data": data, "snapshot": d["data"]})
    return {"slug": backup.get("slug"), "backupTakenAt": backup.get("takenAt"),
            "moved": entries, "inPlace": in_place, "resolved": []}


def restore_ops(plan, current):
    """(batches, held). The next writes, from the saved plan and a fresh read.

    A new-collection document is deleted only once a read shows its old-collection copy
    in place, and only while it still equals the plan's snapshot. asks, owl and people are
    only ever updated, and only from the snapshot. Anything else someone changed since the
    plan was built is held for a person, never overwritten. A person lists what they have
    settled by hand in the plan's "resolved" list, and it is skipped from then on."""
    resolved = set(plan.get("resolved") or [])
    groups, held = [], []
    for e in plan["moved"]:
        if "%s/%s" % (e["to"], e["id"]) in resolved:
            continue
        old_doc = by_id(current, e["to"]).get(e["id"])
        new_doc = by_id(current, e["from"]).get(e["id"])
        if new_doc is None:
            if old_doc is None:
                held.append("%s/%s" % (e["from"], e["id"]))
            continue
        if canon(new_doc["data"]) != canon(e["snapshot"]):
            held.append("%s/%s" % (e["from"], e["id"]))
        elif old_doc is None:
            groups.append([{"op": "set", "collection": e["to"], "doc_id": e["id"],
                            "data": e["data"]}])
        elif canon(old_doc["data"]) != canon(e["data"]):
            held.append("%s/%s" % (e["to"], e["id"]))
        else:
            groups.append([{"op": "delete", "collection": e["from"], "doc_id": e["id"],
                            "if_version": new_doc["version"]}])
    for e in plan["inPlace"]:
        key = "%s/%s" % (e["collection"], e["id"])
        if key in resolved:
            continue
        d = by_id(current, e["collection"]).get(e["id"])
        if d is not None and canon(d["data"]) == canon(e["data"]):
            continue
        if d is not None and canon(d["data"]) == canon(e["snapshot"]):
            groups.append([{"op": "update", "collection": e["collection"], "doc_id": e["id"],
                            "data": merge_payload(d["data"], e["data"]),
                            "if_version": d["version"]}])
        else:
            held.append(key)
    return batches(groups), held


def find_restore_plan(folder, backup):
    """An existing restore plan for this slug and backup, or None."""
    slug = backup.get("slug") or ""
    for path in sorted(glob.glob(os.path.join(folder, "restore-plan-%s-*.json" % slug[:8]))):
        try:
            plan = load(path)
        except (OSError, ValueError):
            continue
        if plan.get("slug") == slug and plan.get("backupTakenAt") == backup.get("takenAt"):
            return path
    return None


def check_restore(backup, after, plan=None):
    """Compares data (not version) for every unchanged document. Returns failures."""
    fails = []
    unmapped = set()
    for key in (plan or {}).get("resolved", []):
        unmapped.add(tuple(key.split("/", 1)))
    for e in (plan or {}).get("moved", []):
        if e["source"] != "backup":
            unmapped.add((e["to"], e["id"]))
    for e in (plan or {}).get("inPlace", []):
        if e["source"] != "backup":
            unmapped.add((e["collection"], e["id"]))
    for new in UNMOVED:
        n = len(docs(after, new))
        if n:
            fails.append("%s is not empty: %d documents" % (new, n))
    for name in list(MOVED) + list(IN_PLACE):
        now = by_id(after, name)
        for b in docs(backup, name):
            if (name, b["id"]) in unmapped:
                continue
            d = now.get(b["id"])
            if d is None:
                fails.append("%s/%s is missing" % (name, b["id"]))
                continue
            diff = first_diff(b["data"], d["data"])
            if diff:
                fails.append("%s/%s %s: %s vs %s" % (name, b["id"], diff[0], show(diff[1]),
                                                     show(diff[2])))
    return fails


def externalise(groups_of_batches, out):
    """Write each op's data to its own file next to out, so the session passes file_path
    to the database tool and never retypes a document."""
    folder = os.path.splitext(os.path.abspath(out))[0] + "-data"
    n = 0
    result = []
    for batch in groups_of_batches:
        new_batch = []
        for op in batch:
            op = dict(op)
            if "data" in op:
                os.makedirs(folder, exist_ok=True)
                n += 1
                path = os.path.join(folder, "%04d-%s-%s.json" % (n, op["collection"], op["doc_id"]))
                with open(path, "w", encoding="utf-8") as f:
                    json.dump(op.pop("data"), f, ensure_ascii=False)
                op["file_path"] = path
            new_batch.append(op)
        result.append(new_batch)
    return result


# ---------- backups on disk ----------

def check_ready(backup_dir, slug, cleared_at):
    """Path of the backup step 2 uses, or None: the earliest before-rename backup for this
    slug taken after --cleared-at and after the last completed restore."""
    cleared = parse_time(cleared_at)
    floor = cleared
    for path in glob.glob(os.path.join(backup_dir, "restore-done-%s-*.json" % slug[:8])):
        try:
            done = load(path)
        except (OSError, ValueError):
            continue
        if done.get("slug") == slug and done.get("completedAt"):
            floor = max(floor, parse_time(done["completedAt"]))
    best = None
    pattern = os.path.join(backup_dir, "board-%s-before-rename-*.json" % slug[:8])
    for path in sorted(glob.glob(pattern)):
        if not re.search(r"-before-rename-\d{8}-\d{4}\.json$", path):
            continue
        try:
            b = load(path)
            taken = parse_time(b["takenAt"])
        except (OSError, ValueError, KeyError, TypeError):
            continue
        if b.get("slug") != slug or taken <= floor:
            continue
        if best is None or taken < best[0]:
            best = (taken, path)
    return best[1] if best else None


def check_declaration(declaration, rules):
    """True when the declaration names collections or the rules mention any board
    collection name (a word match, so it errs towards stopping)."""
    db = declaration.get("db") if isinstance(declaration, dict) else declaration
    if db:
        return True
    text = rules if isinstance(rules, str) else canon(rules)
    return any(re.search(r"\b%s\b" % n, text) for n in KNOWN)


class BadDump(Exception):
    pass


def assemble(dump_dir, index, slug, taken_at=None):
    """Build a board file from the database tool's out_dir dumps.

    <dump-dir>/<collection>/<id>.json holds each document's data exactly as the tool saved
    it. index is {"<collection>": {"<id>": {"version": n, "bytes": n}}}, copied from the
    tool's listing; each file's size must equal its listed bytes."""
    board = {"slug": slug,
             "takenAt": taken_at or datetime.datetime.now(datetime.timezone.utc)
             .strftime("%Y-%m-%dT%H:%M:%SZ"),
             "collections": {}}
    for name in sorted(os.listdir(dump_dir)):
        sub = os.path.join(dump_dir, name)
        if not os.path.isdir(sub):
            continue
        items = []
        if not isinstance(index.get(name, {}), dict):
            raise ValueError("index entry %s must be an object of documents" % name)
        listed = dict(index.get(name, {}))
        for f in sorted(os.listdir(sub)):
            if not f.endswith(".json"):
                continue
            doc_id, path = f[:-5], os.path.join(sub, f)
            meta = listed.pop(doc_id, None)
            if meta is not None and not (isinstance(meta, dict)
                                         and isinstance(meta.get("version"), int)
                                         and isinstance(meta.get("bytes"), int)):
                raise ValueError("index entry %s/%s must be {\"version\": <whole number>, "
                                 "\"bytes\": <whole number>}" % (name, doc_id))
            if meta is None:
                raise BadDump("%s/%s is not in the index" % (name, doc_id))
            size = os.path.getsize(path)
            if size != meta["bytes"]:
                raise BadDump("%s/%s is %d bytes, the listing said %d"
                              % (name, doc_id, size, meta["bytes"]))
            items.append({"id": doc_id, "version": meta["version"], "data": load(path)})
        if listed:
            raise BadDump("%s/%s is in the index but has no file" % (name, sorted(listed)[0]))
        board["collections"][name] = items
    for name in index:
        if name not in board["collections"] and index[name]:
            raise BadDump("%s is in the index but has no folder" % name)
    return board


# ---------- command line ----------

def main(argv=None):
    p = argparse.ArgumentParser(description="2026-12 board rename: map and checks (spec 010)")
    sub = p.add_subparsers(dest="cmd", required=True)

    s = sub.add_parser("assemble")
    s.add_argument("dump_dir"); s.add_argument("--index", required=True)
    s.add_argument("--slug", required=True)
    s.add_argument("--taken-at"); s.add_argument("--out", required=True)
    s = sub.add_parser("check-backup")
    s.add_argument("tmp"); s.add_argument("fresh"); s.add_argument("--singles")
    s.add_argument("--list-long", action="store_true")
    s = sub.add_parser("check-ready")
    s.add_argument("backup_dir"); s.add_argument("slug"); s.add_argument("--cleared-at", required=True)
    s = sub.add_parser("check-declaration")
    s.add_argument("declaration"); s.add_argument("rules")
    s = sub.add_parser("map")
    s.add_argument("board"); s.add_argument("--out")
    s = sub.add_parser("unmap")
    s.add_argument("backup"); s.add_argument("current"); s.add_argument("--out")
    s = sub.add_parser("rename-plan")
    s.add_argument("backup"); s.add_argument("current"); s.add_argument("--out", required=True)
    s = sub.add_parser("verify")
    s.add_argument("files", nargs="+", metavar="FILE")
    s.add_argument("--after-release", action="store_true")
    s = sub.add_parser("restore-plan")
    s.add_argument("backup"); s.add_argument("current"); s.add_argument("--out", required=True)
    s = sub.add_parser("restore-ops")
    s.add_argument("plan"); s.add_argument("current"); s.add_argument("--out", required=True)
    s = sub.add_parser("check-restore")
    s.add_argument("backup"); s.add_argument("after"); s.add_argument("--plan")
    a = p.parse_args(argv)
    try:
        return run(p, a)
    except (OSError, ValueError, KeyError, TypeError, AttributeError, IndexError) as e:
        print("Bad input: %s: %s" % (type(e).__name__, e))
        return 2


def run(p, a):
    if a.cmd == "assemble":
        try:
            board = assemble(a.dump_dir, load(a.index), a.slug, a.taken_at)
        except BadDump as e:
            print("Backup check failed: %s. Nothing was renamed." % e)
            return 1
        for name in board["collections"]:
            if name not in KNOWN:
                print("Stopped: collection %s isn't in the field map." % name)
                return 1
        save(a.out, board)
        print("Wrote %s: %s" % (a.out, ", ".join("%s %d" % (k, len(v))
                                                 for k, v in board["collections"].items())))
        return 0
    if a.cmd == "check-backup":
        if a.list_long:
            for name, items in sorted(load(a.tmp).get("collections", {}).items()):
                for d in items:
                    if has_long_text(d["data"]):
                        print("%s/%s" % (name, d["id"]))
            return 0
        msgs = check_backup(load(a.tmp), load(a.fresh), a.singles)
        print("\n".join(msgs) if msgs else "Backup check passed")
        return 1 if msgs else 0
    if a.cmd == "check-ready":
        path = check_ready(a.backup_dir, a.slug, a.cleared_at)
        print(path or "No checked backup for this board. Run step 1 first.")
        return 0 if path else 1
    if a.cmd == "check-declaration":
        if check_declaration(load(a.declaration), load(a.rules)):
            print("Stopped: the page declares collections. Publish the interim page first.")
            return 1
        print("Declaration check passed: no collections declared")
        return 0
    if a.cmd == "map":
        out = map_board(load(a.board))
        if a.out:
            save(a.out, out)
        else:
            print(json.dumps(out, ensure_ascii=False, indent=1, sort_keys=True))
        return 0
    if a.cmd == "unmap":
        backup, current = load(a.backup), load(a.current)
        out = {"slug": current.get("slug"), "takenAt": current.get("takenAt"), "collections": {}}
        for name, items in current.get("collections", {}).items():
            src = UNMOVED.get(name, name)
            saved = by_id(backup, src)
            for d in items:
                hint = saved.get(d["id"], {}).get("data")
                target, data = unmap_doc(name, d["id"], d["data"], hint)
                out["collections"].setdefault(target, []).append(
                    {"id": d["id"], "version": d.get("version"), "data": data})
        if a.out:
            save(a.out, out)
        else:
            print(json.dumps(out, ensure_ascii=False, indent=1, sort_keys=True))
        return 0
    if a.cmd == "rename-plan":
        backup, current = load(a.backup), load(a.current)
        for name in current.get("collections", {}):
            if name not in KNOWN:
                print("Stopped: collection %s isn't in the field map." % name)
                return 1
        plan = rename_plan(backup, current)
        n = len(plan["rename"])
        both = externalise(plan["rename"] + plan["inPlace"], a.out)
        plan["rename"], plan["inPlace"] = both[:n], both[n:]
        save(a.out, plan)
        print("Plan %s: %d rename batches, %d in-place batches" % (
            a.out, len(plan["rename"]), len(plan["inPlace"])))
        if plan["changed"]:
            print("Stopped: %d documents changed after the backup:" % len(plan["changed"]))
            for c in plan["changed"]:
                print("- " + c)
            return 1
        return 0
    if a.cmd == "verify":
        if a.after_release:
            if len(a.files) != 1:
                p.error("verify --after-release takes one file: <after>")
            fails = verify({}, load(a.files[0]), after_release=True)
        else:
            if len(a.files) != 2:
                p.error("verify takes two files: <backup> <after>")
            fails = verify(load(a.files[0]), load(a.files[1]))
        for f in fails:
            print("Verify failed: " + f)
        if not fails:
            print("Verify passed")
        return 1 if fails else 0
    if a.cmd == "restore-plan":
        backup = load(a.backup)
        found = find_restore_plan(os.path.dirname(os.path.abspath(a.out)), backup)
        if found:
            print("Using the saved plan %s" % found)
            return 0
        plan = restore_plan(backup, load(a.current))
        save(a.out, plan)
        print("Wrote %s: %d moved, %d in place" % (a.out, len(plan["moved"]),
                                                  len(plan["inPlace"])))
        return 0
    if a.cmd == "restore-ops":
        ops, held = restore_ops(load(a.plan), load(a.current))
        ops = externalise(ops, a.out)
        save(a.out, {"batches": ops, "held": held})
        print("Wrote %s: %d batches, %d writes" % (a.out, len(ops), sum(len(b) for b in ops)))
        if held:
            print("Stopped: %d documents changed after the backup:" % len(held))
            for c in held:
                print("- " + c)
            return 1
        return 0
    if a.cmd == "check-restore":
        fails = check_restore(load(a.backup), load(a.after), load(a.plan) if a.plan else None)
        for f in fails:
            print("Restore check failed: " + f)
        if not fails:
            print("Restore check passed")
        return 1 if fails else 0
    return 2


if __name__ == "__main__":
    sys.exit(main())
