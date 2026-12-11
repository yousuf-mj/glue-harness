#!/usr/bin/env bash
# Tests for spec 021 (verify-lock.sh, C2, AC-21.4). Run: bash scripts/test_verify-lock.sh
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
L="$root/core/skills/build-from-spec/scripts/verify-lock.sh"
fails=0
check(){ if [ "$2" = "$3" ]; then echo "ok   - $1"; else echo "FAIL - $1 (want [$3] got [$2])"; fails=$((fails+1)); fi; }
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
r="$t/repo"; mkdir -p "$r/sub/deeper"; git -C "$r" init -q
git -C "$r" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
g="$(cd "$r" && git rev-parse --path-format=absolute --git-common-dir)"
lk="$g/verify-app.lock"
run(){ (cd "$r" && bash "$L" "$@" 2>&1; echo "rc=$?"); }
# set a file's modification time to $2 seconds ago
age(){ touch -t "$(python3 -c "import time,sys; print(time.strftime('%Y%m%d%H%M.%S', time.localtime(time.time()-int(sys.argv[1]))))" "$2")" "$1"; }
reset(){ rm -rf "$g"/verify-app.lock*; }

check "T2 executable" "$(test -x "$L" && echo yes)" "yes"
check "T2 take" "$(run take app feat/a)" "taken
rc=0"
check "T2 owner holds time and branch" "$(grep -c -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z feat/a$' "$lk/owner")" "1"
check "T2 no .owner.tmp left" "$(test -e "$lk/.owner.tmp" && echo left)" ""
age "$lk/owner" 600
check "T2 re-entrant take by the same branch" "$(run take app feat/a)" "taken
rc=0"
check "T2 re-entrant take refreshes owner" "$(python3 -c "import os,time,sys; print('fresh' if time.time()-os.path.getmtime(sys.argv[1]) < 60 else 'old')" "$lk/owner")" "fresh"
since="$(cut -d' ' -f1 "$lk/owner")"
check "T2 held: exit 4 and message" "$(run take app feat/b)" "held by feat/a since $since
rc=4"
s=$(date +%s); out="$(run take app feat/b --wait 6)"; e=$(date +%s)
check "T2 held with --wait 6 polls then exits 4" "$out:$(( e-s >= 5 && e-s <= 9 ))" "held by feat/a since $since
rc=4:1"
# extra test (reason: proves C2's polling picks up a release during the wait)
( sleep 2; cd "$r" && bash "$L" release app feat/a >/dev/null 2>&1 ) &
check "T2 a waiter takes the lock once it is released" "$(cd "$r" && bash "$L" take app feat/b --wait 15 2>&1; echo "rc=$?")" "taken
rc=0"
wait
reset

# stale by an old owner
run take app feat/a >/dev/null; age "$lk/owner" 1801
check "T2 stale owner (over 30 minutes) is broken" "$(run take app feat/b)" "taken
rc=0"
check "T2 stale break leaves the new owner and no mutex" "$(cut -d' ' -f2 "$lk/owner"):$(test -e "$lk.break" && echo mutex)" "feat/b:"
age "$lk/owner" 1700
check "T2 owner touched 28 minutes ago is held" "$(run take app feat/c | tail -1)" "rc=4"
reset

# ownerless locks
mkdir "$lk"
check "T2 young ownerless lock is held" "$(run take app feat/a | tail -1)" "rc=4"
age "$lk" 61
check "T2 old ownerless lock is broken" "$(run take app feat/a)" "taken
rc=0"
reset

# a stale-break mutex
run take app feat/a >/dev/null; age "$lk/owner" 1801; mkdir "$lk.break"
check "T2 young break mutex: lock counts as held" "$(run take app feat/b | tail -1)" "rc=4"
age "$lk.break" 61
check "T2 break mutex over 60 seconds old is removed" "$(run take app feat/b)" "taken
rc=0"
check "T2 mutex gone afterwards" "$(test -e "$lk.break" && echo mutex)" ""
reset

# two takes racing on a stale lock, 20 times
bad=0
for i in $(seq 1 20); do
  run take app feat/old >/dev/null; age "$lk/owner" 1801
  (cd "$r" && bash "$L" take app feat/x > "$t/x.out" 2>&1) & p1=$!
  (cd "$r" && bash "$L" take app feat/y > "$t/y.out" 2>&1) & p2=$!
  wait $p1 $p2
  n=$(cat "$t/x.out" "$t/y.out" | grep -c '^taken$')
  [ "$n" -eq 1 ] || bad=$((bad+1))
  [ -e "$lk.break" ] && bad=$((bad+1))
  reset
done
check "T2 20 races on a stale lock: exactly one taken each" "$bad" "0"
# extra test (reason: proves the breaker re-reads staleness inside the mutex; a race can't hit that gap reliably)
run take app feat/old >/dev/null; age "$lk/owner" 1801
(cd "$r" && VERIFY_LOCK_TEST_PAUSE=2 bash "$L" take app feat/slow > "$t/slow.out" 2>&1) & ps=$!
sleep 0.5; fast="$(run take app feat/fast)"; wait $ps
check "T2 a breaker that saw a stale lock leaves a lock taken meanwhile" "$fast|$(head -1 "$t/slow.out" | cut -d' ' -f1-3)|$(cut -d' ' -f2 "$lk/owner")" "taken
rc=0|held by feat/fast|feat/fast"
reset

# touch
run take app feat/a >/dev/null; age "$lk/owner" 600
check "T2 touch by another branch" "$(run touch app feat/b)" "lock not held by this branch
rc=1"
check "T2 touch by the owner" "$(run touch app feat/a)" "touched
rc=0"
check "T2 touch refreshed owner" "$(python3 -c "import os,time,sys; print('fresh' if time.time()-os.path.getmtime(sys.argv[1]) < 60 else 'old')" "$lk/owner")" "fresh"
check "T2 touch with no lock" "$(run touch other feat/a)" "lock not held by this branch
rc=1"

# release
check "T2 release by another branch changes nothing" "$(run release app feat/b):$(cut -d' ' -f2 "$lk/owner")" "not held by this branch
rc=0:feat/a"
check "T2 release by the owner" "$(run release app feat/a):$(test -e "$lk" && echo still)" "released
rc=0:"
check "T2 release with no lock" "$(run release app feat/a)" "not held by this branch
rc=0"

# break
run take app feat/a >/dev/null
check "T2 break removes any lock" "$(run break app):$(test -e "$lk" && echo still)" "broken
rc=0:"

# limit
check "T2 limit default" "$(run limit)" "600
rc=0"
echo 5 > "$g/verify-lock-wait"
check "T2 limit honours verify-lock-wait" "$(run limit)" "5
rc=0"
rm "$g/verify-lock-wait"

# subfolder and a second worktree share the lock
(cd "$r/sub/deeper" && bash "$L" take app feat/a >/dev/null 2>&1)
check "T2 take from a subfolder uses the common git dir" "$(test -d "$lk" && echo yes)" "yes"
git -C "$r" worktree add -q "$t/wt2" -b wt2 2>/dev/null
check "T2 a second worktree sees the same lock" "$(cd "$t/wt2" && bash "$L" take app feat/b 2>&1 | cut -d' ' -f1-3; echo "rc=${PIPESTATUS[0]}")" "held by feat/a
rc=4"
check "T2 the owner can release from the second worktree" "$(cd "$t/wt2" && bash "$L" release app feat/a)" "released"
reset

# usage
u="verify-lock: usage: limit | take <app> <branch> [--wait N] | touch <app> <branch> | release <app> <branch> | break <app>
rc=2"
check "T2 usage: no arguments" "$(run)" "$u"
check "T2 usage: unknown subcommand" "$(run open app)" "$u"
check "T2 usage: take without a branch" "$(run take app)" "$u"
check "T2 usage: --wait over 60" "$(run take app feat/a --wait 61)" "$u"
check "T2 usage: --wait not a number" "$(run take app feat/a --wait x)" "$u"
check "T2 usage: break without an app" "$(run break)" "$u"

[ "$fails" -eq 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
