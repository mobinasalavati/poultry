# Plan 001: Commit the whole working tree so later plans have a rollback point

> phased-delivery: stage=phase-plan planning_baseline=bceae8d roadmap=unknown

> **Executor instructions**: Follow this plan step by step. Run every
> verification command and confirm the expected result before moving to the
> next step. If anything in the "STOP conditions" section occurs, stop and
> report — do not improvise. When done, update the status row for this plan
> in `plans/README.md`.
>
> **Drift check (run first)**: `git status --porcelain | wc -l`
> Expect a number around 52. If it is 0, this plan has already been executed —
> stop and report that.

## Status

- **Priority**: P1
- **Effort**: S
- **Risk**: LOW
- **Depends on**: none — **every other plan depends on this one**
- **Category**: dx
- **Planned at**: commit `bceae8d`, 2026-08-26

## Why this matters

Right now 52 paths are uncommitted and **52 of the 96 Dart files in the repo
have never been committed at all** — including every file under
`lib/features/*/presentation/`, the whole dashboard, reports, settings,
licensing, backup and notification code, and 30+ test files. The repo has two
commits total.

That means: no rollback if a change goes wrong, no diff to review, and no
commit SHA for the other plans in this directory to detect drift against. Every
other plan in `plans/` modifies code that git currently cannot restore. This
plan does nothing but create that safety net.

## Current state

```
$ git log --oneline
bceae8d docs: add CLAUDE.md with architecture and command guidance
b539f85 feat: establish offline broiler farm persistence foundation

$ git ls-files lib test | wc -l
44
$ find lib test -name '*.dart' | wc -l
96
```

Modified (tracked) files:

```
 M android/app/build.gradle.kts
 M lib/app/app.dart
 M lib/features/daily_logs/data/daily_log_repository.dart
 M lib/features/finance/data/finance_repository.dart
 M lib/features/finance/domain/finance_models.dart
 M lib/features/schedules/data/schedule_repository.dart
 M lib/features/schedules/domain/schedule_models.dart
 M pubspec.lock
 M pubspec.yaml
```

Untracked directories that contain application code (not exhaustive — see
`git status`): `lib/app/app_shell.dart`, `lib/core/backup/`, `lib/core/date/`,
`lib/core/licensing/`, `lib/core/notifications/`,
`lib/features/*/application/`, `lib/features/*/presentation/`,
`lib/features/dashboard/`, `lib/features/reports/`, `lib/features/settings/`,
`lib/features/onboarding/`, `lib/features/licensing/`, and the matching
`test/` trees.

Also untracked: `.agents/`, `.claude/`, `.superpowers/`, `agent/`,
`skills-lock.json`. These are agent-tooling directories, not application code.

Commit message style from `git log` — Conventional Commits, lowercase subject:

```
docs: add CLAUDE.md with architecture and command guidance
feat: establish offline broiler farm persistence foundation
```

## Commands you will need

| Purpose   | Command                        | Expected on success        |
|-----------|--------------------------------|----------------------------|
| Status    | `git status --porcelain`       | lists changes              |
| Analyze   | `flutter analyze`              | `No issues found!`         |
| Tests     | `flutter test`                 | `All tests passed!` (84)   |
| Commit    | `git commit -m "..."`          | exit 0                     |

**Toolchain note**: if `flutter` fails with
`shared.sh: line 5: $'\r': command not found`, you are in WSL calling a Windows
Flutter install. Use the Windows toolchain instead:

```bash
cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter analyze"
cmd.exe /c "cd /d C:\Users\Mobina\Desktop\Projects\Flutter\Poultryfarm && flutter test"
```

`flutter analyze` takes ~140s and `flutter test` ~40s on this machine. Do not
assume they hung.

## Scope

**In scope**:
- `.gitignore` (one addition, step 2)
- Git index and history only. **You will not edit a single line of Dart.**

**Out of scope** (do NOT touch):
- Any file under `lib/`, `test/`, `android/`, `docs/` — no fixes, no
  formatting, no "while I'm here" cleanups. If `flutter analyze` reports a
  problem, that is a STOP condition, not an invitation to fix it.
- `build/`, `.dart_tool/` — already ignored.

## Git workflow

- Work directly on the current branch (`master`). Do not create a branch —
  the point of this plan is to get the existing tree into history where it is.
- Do NOT push. Do not open a PR.

## Steps

### Step 1: Confirm the tree is green before freezing it

Never commit a red tree — it makes the baseline useless.

```bash
flutter analyze
flutter test
```

**Verify**: `flutter analyze` prints `No issues found!` and `flutter test`
prints `All tests passed!` with 84 tests. If either fails, STOP (see STOP
conditions).

### Step 2: Ignore the agent-tooling directories

These are local agent scaffolding, not part of the application. Append to
`.gitignore` (keep the existing content; add at the end):

```gitignore

# Agent tooling (local, not part of the application)
.agents/
.claude/
.superpowers/
agent/
skills-lock.json
```

**Verify**: `git status --porcelain | grep -E '^\?\? (\.agents|\.claude|\.superpowers|agent|skills-lock)'`
→ returns nothing (exit code 1 from grep is the expected result here).

### Step 3: Commit the application source

Stage and commit `lib/` and `test/` together — they are one logical unit (the
tests exercise the code being added).

```bash
git add lib test
git commit -m "feat: add flock, daily log, finance, reports, and settings features

Adds the presentation, application, and remaining core layers that were
developed but never committed: dashboard, reports, settings, onboarding,
licensing, backup, notifications, and date/money helpers, with their tests."
```

**Verify**: `git status --porcelain -- lib test` → returns nothing.

### Step 4: Commit the remaining tracked changes and docs

```bash
git add android/app/build.gradle.kts pubspec.yaml pubspec.lock
git commit -m "chore: add release signing config and app dependencies"

git add docs .gitignore plans
git commit -m "docs: add release checklist, design specs, and advisor plans"
```

**Verify**: `git status --porcelain` → returns nothing at all.

### Step 5: Record the baseline SHA for the other plans

```bash
git rev-parse --short HEAD
```

Take the SHA it prints and write it into `plans/README.md` in the line that
reads `**Baseline commit**: _(set by plan 001)_`, replacing that placeholder
with the actual short SHA. Every other plan's drift check uses it.

**Verify**: `grep -n "Baseline commit" plans/README.md` → shows the line with a
7-character hex SHA, not the placeholder text.

## Test plan

No new tests. This plan changes no behavior. The verification is that the same
84 tests pass before the commits (step 1) and after them (done criteria).

## Done criteria

ALL must hold:

- [ ] `git status --porcelain` returns no output
- [ ] `git log --oneline | wc -l` returns 5 or more
- [ ] `git ls-files lib test | wc -l` returns 96
- [ ] `flutter analyze` exits 0 with `No issues found!`
- [ ] `flutter test` exits 0 with `All tests passed!` and 84 tests
- [ ] `git diff bceae8d..HEAD --stat -- lib test` shows only additions of
      previously untracked files and the 6 already-modified files — no other
      Dart file content changed
- [ ] `plans/README.md` baseline commit line contains a real SHA
- [ ] `plans/README.md` status row for 001 updated

## STOP conditions

Stop and report back (do not improvise) if:

- `flutter analyze` reports any issue, or `flutter test` has any failure, in
  step 1. **Do not fix it.** The whole point of this plan is to capture the
  tree exactly as it is; fixing code here would bury a real change inside a
  bookkeeping commit. Report what failed and stop.
- `git status --porcelain` returns 0 changes at the drift check — someone has
  already committed this tree.
- You find a file containing credentials, a keystore, an API key, or a
  `.env`-style secret among the untracked files. Do not commit it; report the
  path and the kind of credential (never the value) and stop.
- Any untracked file is larger than 5 MB (`find . -type f -size +5M -not -path './.git/*' -not -path './build/*' -not -path './.dart_tool/*'`).
  Large binaries do not belong in git history; report and stop.

## Maintenance notes

- Every other plan in `plans/` states its drift check against the SHA produced
  in step 5. If you skip step 5, later executors have no way to tell whether
  the code drifted out from under their plan.
- A reviewer should check that the diff for step 3 is purely additive — no
  behavioral change should be hiding in this commit.
- Deliberately deferred: splitting the source commit into per-feature commits.
  It would read better in history, but reconstructing a sensible order for
  50 files after the fact is guesswork with no payoff.
