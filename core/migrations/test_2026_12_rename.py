"""Tests for 2026-12-rename.py (spec 010). Fixtures are made up: no board data.

Run from the repo root: python3 -m unittest core/migrations/test_2026_12_rename.py
(pytest runs them too: python3 -m pytest core/migrations/)
"""
import copy
import importlib.util
import io
import json
import os
import subprocess
import tempfile
import unittest
from contextlib import redirect_stdout

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(HERE, "2026-12-rename.py")
REPO = os.path.dirname(os.path.dirname(HERE))
_spec = importlib.util.spec_from_file_location("rename", SCRIPT)
r = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(r)

SLUG = "00000000-test-slug-0000-000000000000"


def doc(i, data, version=1):
    return {"id": i, "version": version, "data": data}


def fixture_board():
    """A small made-up board in the old names, one of each collection."""
    return {"slug": SLUG, "takenAt": "2026-12-01T10:00:00Z", "collections": {
        "realms": [doc("p1", {"name": "App", "order": 1})],
        "sagas": [doc("e1", {"name": "Feature", "realmId": "p1", "trail": ["design"],
                             "stage": "build"})],
        "quests": [
            doc("t1", {"title": "One", "realmId": "p1", "sagaId": "e1", "heroIds": ["u1"],
                       "scrolls": [{"url": "x"}], "state": "onquest",
                       "movedBy": {"from": "planning", "to": "onquest"}}),
            doc("t2", {"title": "Two", "realmId": "p1", "sagaId": None, "state": "ready",
                       "pr": {"state": "merged"}}),
            doc("t3", {"title": "Three", "realmId": "p1", "state": "rumour",
                       "notes": "n" * 600}),
        ],
        "dumps": [doc("i1", {"text": "idea", "chip": {"options": ["t1", "t2"]}})],
        "forge": [doc("r1", {"repo": "org/repo", "realmIds": ["p1"],
                             "open": [{"questId": "t1", "n": 1}],
                             "merged": [{"questId": "t2", "n": 2}]})],
        "campfires": [doc("current", {"week": "2026-48"})],
        "asks": [doc("a1", {"text": "?", "blocks": [{"kind": "quest", "id": "t1"},
                                                    {"kind": "realm", "id": "p1"}]})],
        "owl": [doc("focus-me", {"questId": "t1", "sagaId": "e1"}),
                doc("sweep-latest", {"stale": [{"kind": "saga", "id": "e1"}],
                                     "finishFirst": [{"id": "t2", "state": "ready"}]})],
        "people": [doc("u1", {"heroName": "Sam"})],
    }}


def apply_ops(board, ops):
    """Apply a list of ops to an in-memory board, as the database tool would."""
    b = copy.deepcopy(board)
    cols = b.setdefault("collections", {})
    for op in ops:
        items = cols.setdefault(op["collection"], [])
        found = [d for d in items if d["id"] == op["doc_id"]]
        if "if_version" in op:
            assert found and found[0]["version"] == op["if_version"], op
        if op["op"] == "delete":
            items.remove(found[0])
        elif op["op"] == "set":
            if found:
                found[0]["data"] = copy.deepcopy(op["data"])
                found[0]["version"] += 1
            else:
                items.append(doc(op["doc_id"], copy.deepcopy(op["data"])))
        elif op["op"] == "update":
            d = found[0]
            for k, v in op["data"].items():
                if v == {"__delete__": True}:
                    d["data"].pop(k, None)
                else:
                    d["data"][k] = copy.deepcopy(v)
            d["version"] += 1
    return b


def run_all(board, plan_batches):
    for batch in plan_batches:
        board = apply_ops(board, batch)
    return board


def migrate(backup):
    plan = r.rename_plan(backup, backup)
    return run_all(backup, plan["rename"] + plan["inPlace"])


class U1MapUnmap(unittest.TestCase):
    """U1 -> AC-10.8: each status case maps and unmaps as in Contracts."""

    CASES = [
        # (old state, pr, new state, readyFor added)
        ("rumour", None, "backlog", False),
        ("planning", None, "todo", False),
        ("onquest", None, "in_progress", False),
        ("done", None, "done", False),
        ("abandoned", None, "wont_do", False),
        ("ready", {"state": "merged"}, "ready_to_release", False),
        ("ready", {"state": "open"}, "in_progress", False),
        ("ready", {"state": "closed"}, "todo", True),
        ("ready", None, "todo", True),
    ]

    def test_state_round_trip(self):
        for old, pr, new, ready_for in self.CASES:
            with self.subTest(old=old, pr=pr):
                data = {"state": old, "movedBy": {"from": old, "to": old}}
                if pr:
                    data["pr"] = pr
                coll, mapped = r.map_doc("quests", "t", data)
                self.assertEqual(coll, "tickets")
                self.assertEqual(mapped["state"], new)
                self.assertEqual(mapped["movedBy"], {"from": new, "to": new})
                self.assertEqual(mapped.get("readyFor") == "build", ready_for)
                back_coll, back = r.unmap_doc("tickets", "t", mapped, hint=data)
                self.assertEqual(back_coll, "quests")
                self.assertEqual(back, data)

    def test_unmap_without_backup_takes_first_option(self):
        for new, old in [("backlog", "rumour"), ("todo", "planning"),
                         ("in_progress", "onquest"), ("ready_to_release", "ready"),
                         ("done", "done"), ("wont_do", "abandoned")]:
            with self.subTest(new=new):
                self.assertEqual(r.unmap_doc("tickets", "t", {"state": new})[1]["state"], old)

    def test_finish_first_ready_maps_by_ticket_pr(self):
        board = fixture_board()
        mapped = r.map_board(board)
        sweep = [d for d in mapped["collections"]["owl"] if d["id"] == "sweep-latest"][0]
        self.assertEqual(sweep["data"]["finishFirst"][0]["state"], "ready_to_release")
        _, back = r.unmap_doc("owl", "sweep-latest", sweep["data"],
                              hint=board["collections"]["owl"][1]["data"])
        self.assertEqual(back, board["collections"]["owl"][1]["data"])

    def test_every_collection_round_trips(self):
        board = fixture_board()
        quests = r.by_id(board, "quests")
        for name, items in board["collections"].items():
            for d in items:
                with self.subTest(collection=name, id=d["id"]):
                    coll, mapped = r.map_doc(name, d["id"], d["data"], quests)
                    self.assertEqual(r.unmap_doc(coll, d["id"], mapped, d["data"]),
                                     (name, d["data"]))


class U2CheckBackup(unittest.TestCase):
    """U2 -> AC-10.3: check-backup fails on any single changed field and names it."""

    def test_identical_passes(self):
        b = fixture_board()
        with tempfile.TemporaryDirectory() as singles:
            os.makedirs(os.path.join(singles, "quests"))
            t3 = b["collections"]["quests"][2]
            with open(os.path.join(singles, "quests", "t3.json"), "w") as f:
                json.dump(t3["data"], f)
            self.assertEqual(r.check_backup(b, copy.deepcopy(b), singles), [])

    def test_one_nested_field_fails_and_is_named(self):
        b = fixture_board()
        fresh = copy.deepcopy(b)
        fresh["collections"]["forge"][0]["data"]["open"][0]["n"] = 9
        msgs = r.check_backup(b, fresh, None)
        self.assertEqual(msgs, ["Backup check failed: forge r1.open[0].n=1 vs r1.open[0].n=9. "
                                "Nothing was renamed."])

    def test_each_kind_of_difference_fails(self):
        b = fixture_board()
        del b["collections"]["quests"][2]["data"]["notes"]  # no long text: no single reads
        self.assertEqual(r.check_backup(b, copy.deepcopy(b), None), [])
        cases = {
            "u1.version=1 vs u1.version=2":
                lambda f: f["collections"]["people"][0].update(version=2),
            "p1 (present) vs p1 (missing)": lambda f: f["collections"]["realms"].clear(),
            "a1.x=(missing) vs a1.x=1": lambda f: f["collections"]["asks"][0]["data"].update(x=1),
            'p1.order=1 vs p1.order="1"':
                lambda f: f["collections"]["realms"][0]["data"].update(order="1"),
        }
        for named, change in cases.items():
            with self.subTest(named):
                fresh = copy.deepcopy(b)
                change(fresh)
                msgs = r.check_backup(b, fresh, None)
                self.assertEqual(len(msgs), 1)
                self.assertTrue(msgs[0].startswith("Backup check failed: "), msgs)
                self.assertIn(named, msgs[0])
                self.assertTrue(msgs[0].endswith("Nothing was renamed."), msgs)

    def test_long_text_needs_a_matching_single_read(self):
        b = fixture_board()
        msgs = r.check_backup(b, copy.deepcopy(b), None)
        self.assertIn("t3 (long text)", msgs[0])
        with tempfile.TemporaryDirectory() as singles:
            os.makedirs(os.path.join(singles, "quests"))
            bad = copy.deepcopy(b["collections"]["quests"][2]["data"])
            bad["notes"] = "n" * 599
            with open(os.path.join(singles, "quests", "t3.json"), "w") as f:
                json.dump(bad, f)
            msgs = r.check_backup(b, copy.deepcopy(b), singles)
            self.assertIn("(single read)", msgs[0])

    def test_assemble_takes_data_as_saved_and_checks_listed_bytes(self):
        b = fixture_board()
        with tempfile.TemporaryDirectory() as t:
            index = {}
            for name, items in b["collections"].items():
                os.makedirs(os.path.join(t, name))
                for d in items:
                    path = os.path.join(t, name, d["id"] + ".json")
                    with open(path, "w") as f:
                        json.dump(d["data"], f, indent=2)
                    index.setdefault(name, {})[d["id"]] = {
                        "version": d["version"], "bytes": os.path.getsize(path)}
            got = r.assemble(t, index, SLUG, b["takenAt"])
            self.assertEqual(got, b)
            index["quests"]["t1"]["bytes"] += 1
            with self.assertRaises(r.BadDump):
                r.assemble(t, index, SLUG)

    def test_unknown_collection_and_start_guard_stop(self):
        b = fixture_board()
        b["collections"]["mystery"] = []
        self.assertEqual(r.check_backup(b, b, None),
                         ["Stopped: collection mystery isn't in the field map."])
        b = fixture_board()
        b["collections"]["tickets"] = [doc("t9", {})]
        self.assertTrue(r.check_backup(b, b, None)[0].startswith("Stopped: tickets already"))


class U3Verify(unittest.TestCase):
    """U3 -> AC-10.7: verify on fixtures that break each check in turn."""

    def setUp(self):
        self.backup = fixture_board()
        self.after = migrate(self.backup)

    def run_cli(self, *args):
        buf = io.StringIO()
        with redirect_stdout(buf):
            rc = r.main(list(args))
        return rc, buf.getvalue()

    def test_clean_migration_passes(self):
        self.assertEqual(r.verify(self.backup, self.after), [])
        with tempfile.TemporaryDirectory() as t:
            b, a = os.path.join(t, "b.json"), os.path.join(t, "a.json")
            r.save(b, self.backup)
            r.save(a, self.after)
            self.assertEqual(self.run_cli("verify", b, a), (0, "Verify passed\n"))
            self.assertEqual(self.run_cli("verify", "--after-release", a),
                             (0, "Verify passed\n"))

    def breaks(self, change):
        after = copy.deepcopy(self.after)
        change(after)
        return r.verify(self.backup, after)

    def test_each_check_fails_on_its_own(self):
        c = lambda a, n: a["collections"].setdefault(n, [])
        cases = {
            "(1)": lambda a: c(a, "quests").append(doc("t1", {})),
            "(2)": lambda a: c(a, "people").clear(),
            "(3)": lambda a: c(a, "catchups").clear(),
            "(4)": lambda a: c(a, "projects")[0]["data"].update(name="Changed"),
            "(5)": lambda a: c(a, "epics")[0]["data"].update(projectId="nope"),
            "(6)": lambda a: c(a, "asks")[0]["data"].update(blocks=[{"kind": "quest",
                                                                      "id": "t1"}]),
        }
        for check, change in cases.items():
            with self.subTest(check):
                fails = self.breaks(change)
                self.assertTrue(fails, check)
                self.assertTrue(any(f.startswith(check) for f in fails), fails)

    def test_old_field_name_fails_check_6(self):
        fails = self.breaks(lambda a: a["collections"]["people"][0]["data"].update(heroName="x"))
        self.assertTrue(any(f.startswith("(6)") and "old field name" in f for f in fails))

    def test_failure_wording(self):
        after = copy.deepcopy(self.after)
        after["collections"]["quests"] = [doc("t1", {})]
        with tempfile.TemporaryDirectory() as t:
            b, a = os.path.join(t, "b.json"), os.path.join(t, "a.json")
            r.save(b, self.backup)
            r.save(a, after)
            rc, out = self.run_cli("verify", b, a)
            self.assertEqual(rc, 1)
            self.assertIn("Verify failed: (1) quests is not empty: 1 documents\n", out)

    def test_single_values_where_lists_are_expected(self):
        after = copy.deepcopy(self.after)
        r.by_id(after, "pullRequests")["r1"]["data"]["projectIds"] = "p1"
        r.by_id(after, "inbox")["i1"]["data"]["chip"]["options"] = "t1"
        self.assertFalse([f for f in r.verify(self.backup, after) if f.startswith("(5)")])

    def test_after_release_runs_only_1_5_6(self):
        after = copy.deepcopy(self.after)
        after["collections"]["people"].clear()          # (2) would fail
        after["collections"]["projects"].append(doc("p9", {"name": "New"}))  # (3), (4)
        self.assertEqual(r.verify({}, after, after_release=True), [])
        after["collections"]["epics"][0]["data"]["projectId"] = "gone"
        self.assertTrue(r.verify({}, after, after_release=True)[0].startswith("(5)"))


class U4Restore(unittest.TestCase):
    """U4 -> AC-10.6: restore on fixtures leaves asks, owl and people present."""

    def restore(self, backup, current):
        plan = r.restore_plan(backup, current)
        board = current
        for _ in range(5):
            ops, held = r.restore_ops(plan, board)
            self.assertEqual(held, [])
            if not ops:
                break
            for batch in ops:
                for op in batch:
                    if op["collection"] in r.IN_PLACE:
                        self.assertNotEqual(op["op"], "delete", op)
                board = apply_ops(board, batch)
        return plan, board

    def test_restore_brings_back_the_backup(self):
        backup = fixture_board()
        plan, after = self.restore(backup, migrate(backup))
        for name in r.IN_PLACE:
            self.assertEqual(len(after["collections"][name]), len(backup["collections"][name]))
        self.assertEqual(r.check_restore(backup, after, plan), [])

    def test_work_after_the_migration_is_kept(self):
        backup = fixture_board()
        current = migrate(backup)
        t1 = [d for d in current["collections"]["tickets"] if d["id"] == "t1"][0]
        t1["data"]["state"] = "ready_to_release"
        current["collections"]["tickets"].append(doc("t4", {"title": "New", "state": "todo",
                                                            "projectId": "p1"}))
        plan, after = self.restore(backup, current)
        quests = r.by_id(after, "quests")
        self.assertEqual(quests["t1"]["data"]["state"], "ready")
        self.assertEqual(quests["t4"]["data"], {"title": "New", "state": "planning",
                                                "realmId": "p1"})
        self.assertEqual(r.check_restore(backup, after, plan), [])
        self.assertTrue(r.check_restore(backup, after, None))  # t1 differs without the plan

    def test_old_name_write_after_migration_is_a_conflict_not_overwritten(self):
        backup = fixture_board()
        current = migrate(backup)
        current["collections"]["realms"].append(doc("p1", {"name": "Written late"}))
        plan = r.restore_plan(backup, current)
        batches, held = r.restore_ops(plan, current)
        self.assertEqual(held, ["realms/p1"])
        self.assertFalse([op for b in batches for op in b if op["doc_id"] == "p1"])
        plan["resolved"] = ["realms/p1"]  # a person settled it by hand
        self.assertEqual(r.restore_ops(plan, current)[1], [])

    def test_edits_between_rounds_are_held_not_lost(self):
        backup = fixture_board()
        current = migrate(backup)
        plan = r.restore_plan(backup, current)
        board = run_all(current, r.restore_ops(plan, current)[0])
        r.by_id(board, "tickets")["t1"]["data"]["title"] = "Retitled mid-restore"
        r.by_id(board, "asks")["a1"]["data"]["answer"] = "typed mid-restore"
        batches, held = r.restore_ops(plan, board)
        self.assertEqual(held, ["tickets/t1", "asks/a1"])
        self.assertFalse([op for b in batches for op in b if op["doc_id"] in ("t1", "a1")])
        board2 = copy.deepcopy(current)
        r.by_id(board2, "asks")["a1"]["data"]["answer"] = "typed before round 1"
        self.assertEqual(r.restore_ops(plan, board2)[1], ["asks/a1"])

    def test_restore_plan_is_reused_across_sessions(self):
        backup = fixture_board()
        current = migrate(backup)
        with tempfile.TemporaryDirectory() as t:
            b, c = os.path.join(t, "b.json"), os.path.join(t, "c.json")
            r.save(b, backup)
            r.save(c, current)
            first = os.path.join(t, "restore-plan-%s-20261201-1000.json" % SLUG[:8])
            second = os.path.join(t, "restore-plan-%s-20261201-1100.json" % SLUG[:8])
            buf = io.StringIO()
            with redirect_stdout(buf):
                self.assertEqual(r.main(["restore-plan", b, c, "--out", first]), 0)
                self.assertEqual(r.main(["restore-plan", b, c, "--out", second]), 0)
            self.assertIn("Using the saved plan %s" % first, buf.getvalue())
            self.assertFalse(os.path.exists(second))

    def test_new_document_deleted_only_after_old_write_is_read_back(self):
        backup = fixture_board()
        current = migrate(backup)
        plan = r.restore_plan(backup, current)
        first = [op for b in r.restore_ops(plan, current)[0] for op in b]
        self.assertFalse([op for op in first if op["op"] == "delete"])


class RenamePlan(unittest.TestCase):
    """Extra (AC-10.4, AC-10.5): the rehearsal can't reach the board from a build session,
    so the rename cases and the step 2 refusal are proved here too."""

    def test_three_cases_and_changed_docs_kept(self):
        backup = fixture_board()
        current = copy.deepcopy(backup)
        # Case 2: a re-run after a stop: tickets already has t1.
        _, t1 = r.map_doc("quests", "t1", backup["collections"]["quests"][0]["data"])
        current["collections"]["tickets"] = [doc("t1", t1)]
        # Case 3: an old document changed after the backup.
        current["collections"]["quests"][1]["data"]["title"] = "Edited"
        current["collections"]["quests"][1]["version"] = 2
        plan = r.rename_plan(backup, current)
        self.assertEqual(plan["changed"], ["quests/t2"])
        ops = [op for b in plan["rename"] for op in b]
        self.assertFalse([op for op in ops if op["doc_id"] == "t2"])
        t1_ops = [op for op in ops if op["doc_id"] == "t1"]
        self.assertEqual([(op["op"], op["collection"]) for op in t1_ops], [("delete", "quests")])
        t3_ops = [op for op in ops if op["doc_id"] == "t3"]
        self.assertEqual([(op["op"], op["collection"]) for op in t3_ops],
                         [("set", "tickets"), ("delete", "quests")])
        after = run_all(current, plan["rename"])
        self.assertEqual(len([d for d in after["collections"]["tickets"] if d["id"] == "t1"]), 1)

    def test_stop_halfway_and_rerun_has_no_duplicates(self):
        backup = fixture_board()
        plan = r.rename_plan(backup, backup)
        ops = [op for b in plan["rename"] for op in b]
        half = apply_ops(backup, ops[:5])  # stops between a set and its delete
        plan2 = r.rename_plan(backup, half)
        self.assertEqual(plan2["changed"], [])
        after = run_all(half, plan2["rename"] + plan2["inPlace"])
        self.assertEqual(r.verify(backup, after), [])

    def test_documents_already_in_the_new_form_are_skipped(self):
        backup = fixture_board()
        plan = r.rename_plan(backup, migrate(backup))
        self.assertEqual((plan["changed"], plan["rename"], plan["inPlace"]), ([], [], []))

    def test_batches_hold_at_most_50_and_keep_pairs(self):
        groups = [[{"n": i}, {"n": i}] for i in range(40)]
        out = r.batches(groups)
        self.assertTrue(all(len(b) <= 50 for b in out))
        self.assertEqual(sum(len(b) for b in out), 80)

    def test_cli_prints_wording_22(self):
        backup = fixture_board()
        current = copy.deepcopy(backup)
        current["collections"]["realms"][0]["data"]["name"] = "Edited"
        with tempfile.TemporaryDirectory() as t:
            b, c, o = (os.path.join(t, n) for n in ("b.json", "c.json", "p.json"))
            r.save(b, backup)
            r.save(c, current)
            buf = io.StringIO()
            with redirect_stdout(buf):
                rc = r.main(["rename-plan", b, c, "--out", o])
            self.assertEqual(rc, 1)
            self.assertIn("Stopped: 1 documents changed after the backup:\n- realms/p1\n",
                          buf.getvalue())

    def test_check_ready(self):
        with tempfile.TemporaryDirectory() as t:
            def put(name, obj):
                r.save(os.path.join(t, name), obj)
            cleared = "2026-12-01T09:00:00Z"
            self.assertIsNone(r.check_ready(t, SLUG, cleared))
            put("board-%s-before-restore-20261201-1100.json" % SLUG[:8],
                dict(fixture_board(), takenAt="2026-12-01T11:00:00Z"))
            put("board-%s-before-rename-20261201-0800.json" % SLUG[:8],
                dict(fixture_board(), takenAt="2026-12-01T08:00:00Z"))
            put("board-%s-before-rename-20261201-1000.json.tmp" % SLUG[:8], fixture_board())
            self.assertIsNone(r.check_ready(t, SLUG, cleared))
            put("board-%s-before-rename-20261201-1000.json" % SLUG[:8], fixture_board())
            put("board-%s-before-rename-20261201-1200.json" % SLUG[:8],
                dict(fixture_board(), takenAt="2026-12-01T12:00:00Z"))
            earliest = os.path.join(t, "board-%s-before-rename-20261201-1000.json" % SLUG[:8])
            self.assertEqual(r.check_ready(t, SLUG, cleared), earliest)
            self.assertIsNone(r.check_ready(t, SLUG[:8] + "-other", cleared))
            put("restore-done-%s-20261201-1100.json" % SLUG[:8],
                {"slug": SLUG, "completedAt": "2026-12-01T11:00:00Z"})
            self.assertTrue(r.check_ready(t, SLUG, cleared).endswith("1200.json"))
            out = subprocess.run(["python3", SCRIPT, "check-ready", t, SLUG,
                                  "--cleared-at", "2026-12-02T00:00:00Z"],
                                 capture_output=True, text=True)
            self.assertEqual((out.returncode, out.stdout),
                             (1, "No checked backup for this board. Run step 1 first.\n"))

    def test_bad_input_exits_2(self):
        with tempfile.TemporaryDirectory() as t:
            bad = os.path.join(t, "bad.json")
            with open(bad, "w") as f:
                f.write("{not json")
            os.makedirs(os.path.join(t, "dump", "realms"))
            with open(os.path.join(t, "dump", "realms", "p1.json"), "w") as f:
                f.write("{}")
            idx = os.path.join(t, "idx.json")
            r.save(idx, {"realms": {"p1": {"version": 1, "bytes": "2"}}})
            for args in (["verify", "--after-release", bad],
                         ["assemble", os.path.join(t, "dump"), "--index", idx, "--slug", SLUG,
                          "--out", os.path.join(t, "o.json")],
                         ["check-ready", t, SLUG, "--cleared-at", "yesterday"]):
                with self.subTest(args[0]):
                    buf = io.StringIO()
                    with redirect_stdout(buf):
                        self.assertEqual(r.main(args), 2)
                    self.assertTrue(buf.getvalue().startswith("Bad input: "))

    def test_check_declaration(self):
        self.assertFalse(r.check_declaration({"db": {}}, {}))
        self.assertTrue(r.check_declaration({"db": {"quests": {}}}, {}))
        self.assertTrue(r.check_declaration({"db": {}}, {"match": {"quests/{id}": "read"}}))


class U5Names(unittest.TestCase):
    """U5 -> AC-10.2: bash scripts/check-names.sh core/ passes; every whole-file entry
    in the allow list is one of the three migration files. `path:line-text` entries
    (spec 012's reader lines, spec 013's matching rule) allow one line, not a file."""

    def test_check_names_passes(self):
        out = subprocess.run(["bash", "scripts/check-names.sh", "core/"], cwd=REPO,
                             capture_output=True, text=True)
        self.assertEqual((out.returncode, out.stdout.strip()), (0, "check-names: ok"))

    def test_allow_list_only_names_migration_files(self):
        allowed = {"core/migrations/2026-12-rename.md", "core/migrations/2026-12-rename.py",
                   "core/migrations/test_2026_12_rename.py"}
        with open(os.path.join(REPO, "scripts", "check-names.allow")) as f:
            for line in f:
                line = line.strip()
                if line and ":" not in line:
                    self.assertIn(line, allowed)


if __name__ == "__main__":
    unittest.main()
