# How these calendars get published

## The short version

You don't do anything. A Cowork scheduled task runs every Sunday morning, re-checks the eight schools' sites, regenerates the `.ics` files, and pushes them here. GitHub Pages serves them; Google picks up the change within a day or so.

## The chain

1. **Sunday 08:01** — the scheduled task `nj-campus-calendars-weekly-refresh` fires.
2. It re-researches the standing gaps, extends the data tables in `Project Resources/semester_events.py`, and regenerates all eight files with `Project Resources/gen_ics.py`.
3. It validates with `Project Resources/validate_ics.py`, then runs `push-calendars.sh`, which validates again and pushes if anything changed or is still pending.
3a. It confirms `git rev-list --count origin/main..HEAD` is `0`. If it isn't, the task tells you — that check is never suppressed. The hourly launchd job below is the backstop if it still can't push.
4. GitHub Pages redeploys within about a minute.
5. Google refreshes external calendar subscriptions **roughly once every 24 hours**, sometimes less often. A Sunday morning update typically surfaces Monday or Tuesday. That's a Google limitation with no workaround.

The task is silent on a normal, fully-published run. It speaks up if the publish did not land, the generator or validation failed, an event is cancelled or moved, a registration deadline falls within 14 days, or a long-standing gap finally closed.

## Publishing by hand

If you've changed something and want it live now:

```bash
"/Users/xunkaichen/fall-2026-calendars-repo/push-calendars.sh"
```

It prints what it did and appends the same to `~/Library/Logs/campus-calendars-push.log`.

## Checking it actually published

The failure mode worth knowing about: a commit gets made, the push fails, and nothing looks wrong. The working tree is clean, so the old script reported "No changes. Nothing to push." forever after — while the live calendars quietly stayed weeks out of date. That happened on 16 and 24 August 2026 and went unnoticed until someone checked by hand.

To check at any time:

```bash
git -C "/Users/xunkaichen/fall-2026-calendars-repo" fetch -q origin && git -C "/Users/xunkaichen/fall-2026-calendars-repo" rev-list --count origin/main..HEAD
```

`0` means everything is published. Any other number is how many commits are sitting locally, unpublished — just run `push-calendars.sh` again and it will send them.

Both causes are now fixed:

- **The script no longer stops at a clean working tree.** It compares against `origin/main` as well, so pending commits get pushed on the next run instead of being ignored. It also detects divergence (someone pushed from another machine) and refuses rather than making a mess.
- **The log no longer loses output.** It used to pipe through `tee` inside a process substitution; bash does not wait for that to flush before exiting, which is why the two failed runs left no trace at all. It now writes straight to the log file and replays the run to your terminal at the end.

## The safety guard

`push-calendars.sh` **refuses to push** if any calendar is missing, empty, truncated, missing its `BEGIN:`/`END:VCALENDAR` wrapper, has unbalanced event blocks, or has fewer `UID:` lines than events. A corrupt feed reaching subscribers is worse than a stale one — if validation fails, what's live stays the last known-good version and the error lands in the log.

## The two-sided safety net

Publishing is deliberately redundant, because each side fails differently.

**Side 1 — the Cowork task** researches, regenerates, validates, commits and pushes. Its weakness: Claude's sandbox loses network access to github.com intermittently. It was unreachable on 10 Aug, reachable on 11 Aug, unreachable on 16 and 24 Aug, reachable again that evening. Four flips in two weeks.

**Side 2 — an hourly launchd job on this Mac** (`com.nascent.calendars-push`) runs the same script. Your Mac's network has never been the problem. If the task commits but can't push, this picks it up within the hour and publishes it. When there's nothing pending it exits in milliseconds.

That is why the repo lives at `~/fall-2026-calendars-repo` and **not** under `~/Desktop`. macOS TCC denies background launchd agents access to Desktop, Documents and Downloads. The first version of this job did live on the Desktop and failed *every single run* for three months with `Operation not permitted`, status 126, while appearing to be installed. Moving the repo out is what makes the agent work without granting Full Disk Access to `/bin/bash`.

A symlink at the old path (`Fall 2026 Calendars/github-repo`) still resolves for anything that has Desktop access, so existing references keep working.

Check the agent:

```bash
launchctl list | grep calendars-push
```

Second column is the last exit status. `0` is healthy; `126` means TCC is blocking it again — check nothing has moved back under `~/Desktop`.

To stop it:

```bash
launchctl unload ~/Library/LaunchAgents/com.nascent.calendars-push.plist
```

## Turning on Pages (already done, for reference)

Repo → **Settings** → **Pages** → Source: **Deploy from a branch** → Branch `main`, folder `/ (root)`.

Live URLs:

```
https://xkxk9991.github.io/Fall-2026-NJ-University-Calendars/
https://xkxk9991.github.io/Fall-2026-NJ-University-Calendars/rutgers-new-brunswick.ics
https://xkxk9991.github.io/Fall-2026-NJ-University-Calendars/rutgers-newark.ics
https://xkxk9991.github.io/Fall-2026-NJ-University-Calendars/njit.ics
https://xkxk9991.github.io/Fall-2026-NJ-University-Calendars/princeton.ics
https://xkxk9991.github.io/Fall-2026-NJ-University-Calendars/tcnj.ics
https://xkxk9991.github.io/Fall-2026-NJ-University-Calendars/rider.ics
https://xkxk9991.github.io/Fall-2026-NJ-University-Calendars/essex-county-college.ics
https://xkxk9991.github.io/Fall-2026-NJ-University-Calendars/middlesex-college.ics
```

## If a push fails

First check how much is pending (see "Checking it actually published" above). Then check auth:

```bash
gh auth status
```

Then the log:

```bash
tail -40 ~/Library/Logs/campus-calendars-push.log
```
