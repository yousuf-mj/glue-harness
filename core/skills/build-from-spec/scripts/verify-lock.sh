#!/usr/bin/env bash
# verify-lock.sh: one build at a time per app on this machine (spec 021, C2).
#   limit | take <app> <branch> [--wait N] | touch <app> <branch> | release <app> <branch> | break <app>
# The lock is the directory <git common dir>/verify-<app>.lock, so every worktree
# of the repo shares it. It holds `owner`: "<UTC time> <branch>". There is no
# PID: a lock goes stale when `owner` is 30 minutes untouched (or is missing and
# the directory is over 60 seconds old), and a stale lock is broken by an atomic
# mv under a second mutex, <lock>.break.
# Test hook only: VERIFY_LOCK_TEST_PAUSE=<seconds> sleeps before taking the break mutex.
set -u
STALE=1800 YOUNG=60 POLL=5

usage(){ echo "verify-lock: usage: limit | take <app> <branch> [--wait N] | touch <app> <branch> | release <app> <branch> | break <app>"; exit 2; }
name_ok(){ [ -n "$1" ] && [ "${1#*/}" = "$1" ] && [ "${1#.}" = "$1" ]; }

cmd="${1:-}"; [ $# -gt 0 ] && shift
case "$cmd" in
  limit) [ $# -eq 0 ] || usage ;;
  take) { [ $# -eq 2 ] || { [ $# -eq 4 ] && [ "$3" = "--wait" ]; }; } || usage
        wait_for=0
        if [ $# -eq 4 ]; then
          case "$4" in ''|*[!0-9]*) usage ;; esac
          [ "$4" -le 60 ] || usage
          wait_for=$((10#$4))
        fi ;;
  touch|release) [ $# -eq 2 ] || usage ;;
  break) [ $# -eq 1 ] || usage ;;
  *) usage ;;
esac
if [ "$cmd" != limit ]; then
  name_ok "$1" || usage
  [ $# -lt 2 ] || name_ok "${2##*/}" || usage
fi

dir="$(git rev-parse --path-format=absolute --git-common-dir)" || exit 2

if [ "$cmd" = limit ]; then
  n="$(head -n 1 "$dir/verify-lock-wait" 2>/dev/null | tr -d '[:space:]')"
  case "$n" in ''|*[!0-9]*) echo 600 ;; *) echo $((10#$n)) ;; esac
  exit 0
fi

app="$1"; branch="${2:-}"
lock="$dir/verify-$app.lock"
mtx="$lock.break"

mtime(){ stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null; }
age_of(){ local m; m="$(mtime "$1")" || { echo 0; return; }; echo $(( $(date +%s) - m )); }
owner_branch(){ local t b; { read -r t b < "$lock/owner"; } 2>/dev/null && echo "$b"; }
owner_time(){ local t b; { read -r t b < "$lock/owner"; } 2>/dev/null && echo "$t"; }

write_owner(){
  echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) $branch" > "$lock/.owner.tmp" && mv "$lock/.owner.tmp" "$lock/owner"
}

is_stale(){
  [ -d "$lock" ] || return 1
  if [ -e "$lock/owner" ]; then
    [ "$(age_of "$lock/owner")" -ge "$STALE" ]
  else
    [ "$(age_of "$lock")" -gt "$YOUNG" ]
  fi
}

# Break a stale lock and take it, under the break mutex. 0 = taken.
break_stale(){
  # test hook: widen the gap between seeing a stale lock and taking the mutex
  [ -n "${VERIFY_LOCK_TEST_PAUSE:-}" ] && sleep "$VERIFY_LOCK_TEST_PAUSE"
  if ! mkdir "$mtx" 2>/dev/null; then
    [ -d "$mtx" ] && [ "$(age_of "$mtx")" -gt "$YOUNG" ] || return 1
    rm -rf "$mtx"
    mkdir "$mtx" 2>/dev/null || return 1
  fi
  local rc=1 old="$lock.stale-$$-$RANDOM"
  if is_stale && mv "$lock" "$old" 2>/dev/null; then
    rm -rf "$old"
    if mkdir "$lock" 2>/dev/null; then write_owner && rc=0; fi
  fi
  rmdir "$mtx" 2>/dev/null || rm -rf "$mtx"
  return $rc
}

try_take(){
  if mkdir "$lock" 2>/dev/null; then write_owner && return 0; fi
  if [ "$(owner_branch)" = "$branch" ]; then touch "$lock/owner" && return 0; fi
  if [ ! -d "$lock" ]; then  # released between our mkdir and now
    mkdir "$lock" 2>/dev/null && write_owner && return 0
    return 1
  fi
  is_stale && break_stale
}

case "$cmd" in
  take)
    waited=0
    while :; do
      if try_take; then echo taken; exit 0; fi
      [ "$waited" -lt "$wait_for" ] || break
      step=$(( wait_for - waited < POLL ? wait_for - waited : POLL ))
      sleep "$step"; waited=$((waited + step))
    done
    echo "held by $(owner_branch || echo unknown) since $(owner_time || echo unknown)"
    exit 4 ;;
  touch)
    if [ -d "$lock" ] && [ "$(owner_branch)" = "$branch" ] && touch "$lock/owner"; then echo touched; exit 0; fi
    echo "lock not held by this branch"; exit 1 ;;
  release)
    if [ -d "$lock" ] && [ "$(owner_branch)" = "$branch" ]; then rm -rf "$lock"; echo released
    else echo "not held by this branch"; fi
    exit 0 ;;
  break)
    rm -rf "$lock"; echo broken; exit 0 ;;
esac
