# Development Workflow

## Prerequisites

User-global resources (`~/.claude/`), not bundled here; do the step by hand if missing: `user-story-creation` skill (P2), `plan-reviewer` agent (P3).

Bundled in `.claude/`: `ui-designer` (P3), `rails-developer` / `react-developer` (I2), the reviewer agents (I4), and the `start-implementation-phase`, `plan-review-loop` and `subagent-delegation` skills.

## Entry Protocol

When starting or resuming a task:

1. Read this document.
2. Announce the flow (Standard or Lightweight) with a one-line reason.
3. For Standard flow, also announce the issue number, progress file path, current phase, and current step (e.g. `P3`, `I2`).
4. When resuming Standard flow, read `.progress/issue-XXXXX.md` before step 3; it is authoritative for the current step. Progress files are Git-ignored, so they exist only in the main checkout. In a linked worktree, read and update the copy there (the first path in `git worktree list`).

## Choosing the Right Flow

- **Standard**: new features, changes requiring design decisions, multi-file changes
- **Lightweight**: typo fixes, simple bug fixes, small single-file changes

## Standard Flow

Planning (P1-P4) and Implementation (I1-I6) run in separate conversations. Update the progress file as each step completes.

### Plans and User Stories Are Living Documents

The plan is a working hypothesis. Judge each later finding on its merit: "not in the plan" is not by itself a reason to defer. Agree deferrals with the user and record why. When a finding changes a user story or the design direction, update the issue body or the plan comment, and re-sync `~/.claude/plans/issue-XXXXX.md`.

### Planning Phase

- **P1. Create a progress file** — Create the GitHub issue first if there is none, then `.progress/issue-XXXXX.md` (5-digit zero-padded) from the [template](#progress-file-template).
- **P2. Create user stories** — Use the `user-story-creation` skill and put the stories in the issue body. Agree with the user whether the UI changes, and record `UI changes: yes / no`.
- **P3. Create a plan** — Draft with the built-in `Plan` agent and save it to `~/.claude/plans/issue-XXXXX.md`. Ask the user about undecided specifications, including what each new badge, label, icon or status indicator *means* before deciding when it shows.
  - **UI Design Loop** (only if `UI changes: yes`, before the Plan Review Loop) — Have `ui-designer` produce a mockup and iterate until the user approves. Save it as a secret gist (`gh gist create <file>.html --desc "issue-<N> mockup"`), then record the URL on the issue and in the progress file. If the UI decision reverses, update P2 and enter or drop this loop accordingly.
  - **Approved mockup is the contract** — Adding or removing UI elements, or changing when they show, is a spec change: confirm with the user before plan review. Full rule: [`MOCKUP_GUIDELINES.md`](../design/MOCKUP_GUIDELINES.md) § Approval gate.
  - **Plan Review Loop** — Submit the plan (and mockup URL) to `plan-reviewer`; revise and re-submit until no actionable findings remain. See the `plan-review-loop` skill.
- **P4. Document the plan** — Post the plan file verbatim as an issue comment. **Then stop**: propose `/clear`, and let the user start implementation with `/start-implementation-phase <issue-number>`.

### Implementation Phase

- **I1. Create a Git Branch** — From the latest `main`. See [Branch Naming](#branch-naming).
- **I2. Implement** — Write code and tests, and get the domain test suites for the changed areas green (`docs/conventions/TESTING.md`). May be [delegated](#i2-delegation-optional).
- **I3. Testing** — CI runs the full suite on the PR as required checks, so do not run it locally by default. Confirm that every domain the change touches was covered in I2.
- **I4. Local Review** — Dispatch reviewer subagents per the `subagent-delegation` skill. Resolve critical/high findings, or get the user's agreement to defer them.
- **I5. Create a Pull Request** — With a title and description that explain why.
- **I6. Review Response** — Get the required checks green and follow the [Review Response Protocol](#review-response-protocol).

Docs/config-only changes skip the tests in I2 and I3.

## Lightweight Flow

No issue, progress file, or plan needed.

1. **Create a Git Branch** — as I1.
2. **Implement** — as I2, without delegation.
3. **Create a Pull Request** — as I5.
4. **Review Response** — as I6.

## Review Response Protocol

An automated review runs within about 10 minutes of creating the PR.

1. **Launch the poller**: Run `.claude/scripts/wait-for-pr-review.sh <pr-number>` with `run_in_background: true` (up to ~21 minutes).
2. **Wait for notification**: Do not poll manually.
3. **Handle the outcome**:
   - If the poller exited 0 (review detected): fetch the review comments (see [Fetching PR Review Comments](#fetching-pr-review-comments)) and proceed to sub-step 4.
   - If the poller exited 1 (timeout): ask the user whether to continue waiting, skip the review, or investigate. Stop here until the user decides.
4. **Summarize the findings**: List every comment found, grouped by severity / topic.
5. **Propose actions**: For each comment, propose how to address it (fix / defer / dismiss with reasoning).
6. **Ask the user**: Present the summary and proposed actions, then **ask whether to act on them**.
7. **Act on user decision**: Only return to **Implement** if the user confirms any fix is needed. Otherwise proceed to Done.

### On Failure

Failing tests or CI, blocker-level review findings, and fixes the user asked for all return to Implement. If delegation fails, implement directly.

### Fetching PR Review Comments

Fetch **all three** endpoints. Bots such as `claude[bot]` usually post to the second one, so skipping it silently drops their feedback.

1. `gh api repos/{owner}/{repo}/pulls/{id}/reviews` — review bodies
2. `gh api repos/{owner}/{repo}/issues/{id}/comments` — PR-page comments
3. `gh api repos/{owner}/{repo}/pulls/{id}/comments` — inline comments

## I2 Delegation (optional)

Worth considering when the plan spans Rails and the React Admin SPA. The `subagent-delegation` skill holds the rules; `references/contract.md` is canonical for ownership, payload, file caps, completion checks and fallbacks. Branches, the progress file, `config/routes.rb`, `CLAUDE.md`, `docs/**` and `.claude/**` stay with the orchestrator.

## Reference

### Progress File Template

```markdown
# Issue #XX: Title

## Status: In Progress / Done
## Current Phase: Planning / Implementation

## Planning Phase
- [ ] P1 — Create a progress file
- [ ] P2 — Create user stories
  - [ ] UI changes: yes / no — recorded: ___
- [ ] P3 — Create a plan
  - [ ] UI Design Loop (or "N/A") — Mockup gist URL: ___
  - [ ] Plan Review Loop
- [ ] P4 — Document the plan on the issue

## Implementation Phase
- [ ] I1 — Create a Git Branch
- [ ] I2 — Implement
- [ ] I3 — Testing (domain suites; full suite in CI)
- [ ] I4 — Local Review
- [ ] I5 — Create a Pull Request
- [ ] I6 — Review Response
```

### Branch Naming

Follow [Conventional Branch](https://conventional-branch.github.io/): `feature/` or `feat/`, `bugfix/` or `fix/`, `chore/`. The description may start with `issue-123-`.

### Deferred-Decision Parking on GitHub Issues

When the user wants to leave an investigation finding for later ("残しておいて" / "後で決める"), propose a GitHub issue instead of code changes. Sections: 背景, 調査サマリ (`file:line` evidence), 経緯 (related PRs), 検討事項 (options, plus `決定しない — 対応時に判断`), 優先度 (with reasoning), 参考ファイル. Leave out acceptance criteria and an implementation plan; those belong to pick-up time.
