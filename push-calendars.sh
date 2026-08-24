#!/bin/bash
# Validate and publish the campus calendars to GitHub Pages.
#
# Called by the Sunday Cowork task after it regenerates the .ics files, and
# safe to run by hand any time. Exits quickly when there is genuinely nothing
# to publish.
#
# It REFUSES to push if any .ics looks truncated or malformed. A corrupt feed
# reaching subscribers is worse than a stale one.
#
# Notes in PUBLISHING.md.

set -uo pipefail

# Deliberately OUTSIDE ~/Desktop. macOS TCC blocks background launchd agents
# from Desktop/Documents/Downloads, which is why the original hourly job only
# ever produced "Operation not permitted". A symlink at the old Desktop path
# keeps existing references working for anything that does have Desktop access.
REPO="$HOME/fall-2026-calendars-repo"
LOG="$HOME/Library/Logs/campus-calendars-push.log"
EXPECTED_FILES=8

mkdir -p "$(dirname "$LOG")"

# Logging: write STRAIGHT to the file, never through `tee` in a process
# substitution. Bash does not wait for a process substitution to flush before
# the script exits, so `exec > >(tee -a "$LOG")` silently loses output - that
# is exactly why the failed runs of 16 and 24 Aug 2026 left no trace at all.
# Instead we keep the caller's stdout on fd 3 and replay this run's lines to it
# on exit, so a human still sees what happened.
exec 3>&1
LOG_START=$(wc -l < "$LOG" 2>/dev/null || echo 0)
replay() { sed -n "$((LOG_START + 1)),\$p" "$LOG" >&3 2>/dev/null || true; }
trap replay EXIT
exec >>"$LOG" 2>&1

echo "--- $(date '+%Y-%m-%d %H:%M:%S') ---"

cd "$REPO" || { echo "ERROR: repo folder not found at $REPO"; exit 1; }

if [ ! -d .git ]; then
  echo "ERROR: not a git repository. See PUBLISHING.md."
  exit 1
fi

# Refresh remote tracking so the ahead/behind counts below are truthful. A
# failure here is not fatal - we may simply be offline - but it does mean the
# counts are based on stale information, so say so.
if ! git fetch --quiet origin 2>&1; then
  echo "WARNING: git fetch failed. Ahead/behind counts may be stale."
fi

UPSTREAM=$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)
if [ -z "$UPSTREAM" ]; then
  echo "ERROR: branch has no upstream. Run: git push --set-upstream origin main"
  exit 1
fi

DIRTY=0
if ! git diff --quiet || ! git diff --cached --quiet \
   || [ -n "$(git ls-files --others --exclude-standard)" ]; then
  DIRTY=1
fi

AHEAD=$(git rev-list --count "$UPSTREAM"..HEAD 2>/dev/null || echo 0)
BEHIND=$(git rev-list --count HEAD.."$UPSTREAM" 2>/dev/null || echo 0)

# Divergence means someone pushed from elsewhere. Pushing now would either be
# rejected or, if forced, destroy their work. Stop and let a human look.
if [ "$BEHIND" -gt 0 ] && [ "$AHEAD" -gt 0 ]; then
  echo "ERROR: local and $UPSTREAM have diverged ($AHEAD ahead, $BEHIND behind)."
  echo "       Someone published from elsewhere. Reconcile by hand:"
  echo "       git -C \"$REPO\" pull --rebase"
  exit 1
fi

if [ "$BEHIND" -gt 0 ] && [ "$AHEAD" -eq 0 ] && [ "$DIRTY" -eq 0 ]; then
  echo "Local is $BEHIND commit(s) behind $UPSTREAM and has no local work."
  echo "Fast-forwarding."
  git merge --ff-only "$UPSTREAM" || {
    echo "ERROR: fast-forward failed."; exit 1; }
  echo "Up to date. Nothing to push."
  exit 0
fi

# The real "nothing to do" case: clean tree AND nothing waiting to go out.
# Checking the working tree alone is not enough - a commit whose push failed
# leaves a clean tree while the repo is still behind the remote, and the old
# version of this script reported "No changes" forever in that state.
if [ "$DIRTY" -eq 0 ] && [ "$AHEAD" -eq 0 ]; then
  echo "No changes and nothing unpushed. Up to date with $UPSTREAM."
  exit 0
fi

if [ "$AHEAD" -gt 0 ]; then
  echo "$AHEAD commit(s) already committed but not yet on $UPSTREAM - will push."
fi

# ---------------------------------------------------------------- validation
# A missing file is as dangerous as a corrupt one: a regeneration that wrote
# only some calendars would silently drop a school from the site.
n_files=$(ls -1 ./*.ics 2>/dev/null | wc -l | tr -d ' ')
if [ "$n_files" != "$EXPECTED_FILES" ]; then
  echo "ERROR: found $n_files .ics files, expected $EXPECTED_FILES - refusing to push."
  exit 1
fi

TOTAL=0
for f in *.ics; do
  if ! head -1 "$f" | grep -q '^BEGIN:VCALENDAR'; then
    echo "ERROR: $f does not start with BEGIN:VCALENDAR - refusing to push."
    exit 1
  fi
  if ! tail -2 "$f" | grep -q '^END:VCALENDAR'; then
    echo "ERROR: $f does not end with END:VCALENDAR - refusing to push."
    exit 1
  fi
  # grep -c exits 1 on zero matches, hence the `|| true` on each.
  n_begin=$(grep -c '^BEGIN:VEVENT' "$f" || true)
  n_end=$(grep -c '^END:VEVENT' "$f" || true)
  if [ "$n_begin" != "$n_end" ]; then
    echo "ERROR: $f has unbalanced VEVENT blocks ($n_begin/$n_end) - refusing to push."
    exit 1
  fi
  if [ "$n_begin" -eq 0 ]; then
    echo "ERROR: $f contains no events - refusing to push."
    exit 1
  fi
  # Every event needs a UID, or subscribers get duplicates instead of updates.
  n_uid=$(grep -c '^UID:' "$f" || true)
  if [ "$n_uid" != "$n_begin" ]; then
    echo "ERROR: $f has $n_begin events but $n_uid UIDs - refusing to push."
    exit 1
  fi
  TOTAL=$(( TOTAL + n_begin ))
done

echo "Validation passed. $TOTAL events across $n_files calendars."

# ------------------------------------------------------------------- publish
if [ "$DIRTY" -eq 1 ]; then
  git add -A
  if ! git commit -m "Calendar refresh - $(date '+%Y-%m-%d') ($TOTAL events)"; then
    echo "ERROR: commit failed."
    exit 1
  fi
fi

if git push; then
  echo "Pushed successfully. Live at https://xkxk9991.github.io/Fall-2026-NJ-University-Calendars/"
  echo "NOTE: GitHub Pages takes ~1 minute to redeploy; Google polls feeds roughly daily."
else
  echo "ERROR: push failed - the commit is made but NOT published."
  echo "       The repo is now ahead of $UPSTREAM. Re-running this script will"
  echo "       retry the push; it no longer reports 'no changes' in this state."
  echo "       Check: gh auth status   /   git -C \"$REPO\" push"
  exit 1
fi
