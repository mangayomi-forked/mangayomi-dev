---
name: pr-workflows
description: Use when changing, debugging, or explaining the PR merge-gate workflows, bot comment marker, retest/keep-up behavior, or GitHub Actions trigger policy in this repository.
---

# PR workflows

The PR gate is four workflows under `.github/workflows/` plus one
repository ruleset. All share the `merge-gate` commit status.

## Classification

A PR's effective diff is compared against `main` (merge-base to PR head):

- `core`: any change under `packages/mangayomi-core/`, or under the shared
  root packages `packages/mangayomi_sync/` or `packages/mangayomi_sync_host/`.
  Core PRs run core CI, both app CI jobs (forked and shiori), and the sync
  server CI job.
- `ui`: any app change, even when an addon is also touched. Runs only the
  touched app job(s); if an addon is also touched, runs the sync server CI job.
- `addon`: only addon changes under `apps/addons/` (plus root/workflow
  files). Runs only the sync server CI job.
- `other`: root/workflow-only changes. Runs no CI.

Precedence is `core`, then `ui` (if any app is touched), then `addon`, then
`other`. The `core` class is true when either `mangayomi-core` or a shared
sync package is touched; `touch_core` tracks `packages/mangayomi-core/` and
`touch_sync` tracks `packages/mangayomi_sync/` or `packages/mangayomi_sync_host/`.
The `addon` flag tracks touched addon directories
(`apps/addons/<name>/`); `apps/addons/...` is already inside the `apps/*/`
shape, so addon paths do not trigger the extra-file warning. Warnings are
posted for extra files (outside `apps/*/`, `packages/*/`, and
`.github/workflows/`) and for workflow-file touches.

Bot messages name the touched components: `mangayomi-core`, `shared sync
packages`, `sync server`, `mangayomi-f`, and `mangayomi-f-shiori`. A core-class
change to only `mangayomi-core` keeps the wording `core change`; a single
other component is named as `<component> change`; multiple touched components
are named as `changes to a, b and c`. A UI-class change that also touches an
addon says the sync server check passed on success and includes the sync
server failure detail on failure.

## PR Contribution Check (`pr.yml`)

- Trigger: `pull_request_target` on `opened`, `synchronize`, `reopened`,
  `ready_for_review`.
- Classifies the effective diff, sets `merge-gate` pending, runs CI.
- `sync-server` job calls `ci-sync-server.yml` (workflow name `Sync Server CI`,
  job key `check`, display name `sync server check`, summary artifact
  `ci-summary-sync-server`) for `core` PRs and any PR touching an addon.
- Report job downloads `ci-summary-*` artifacts, posts a bot comment with the
  hidden marker, and sets commit status `merge-gate`.
- Gate passes only when the PR is up to date with `main` and checks pass. For
  `other`, it passes when up to date with `main`.
- A core PR may pass with one app failing (the other app passing) but not with
  both failing, core failing, or the sync server check failing. On failure the
  comment names every failed component (core, sync server, and each app) joined
  with `; `, except when the only failures are both apps, which keeps the
  "will likely not work with either" sentence.
- A `ui` PR must pass every touched app job and, when an addon is also touched,
  the sync server check.
- An `addon` PR cannot merge without the sync server check passing.

## PR Maintainer Retest (`pr-retest.yml`)

- Trigger: `workflow_dispatch` with required `pr_number` input, or
  `issue_comment` created whose body starts with `/retest`.
- Only open PRs. For comments, the author must be owner/member/collaborator or
  have write/admin collaborator permission; bots are ignored.
- Reads the latest bot marker from `github-actions` comments and requires the
  marker `head` to equal the PR head. Missing/mismatched marker fails the gate.
- Merges the PR ref onto current `main` through the reusable CI workflows.
  Core retest runs core, both app jobs, and the sync server job; ui retest
  runs touched app jobs and the sync server job if an addon is touched; addon
  retest runs the sync server job; other runs a merge-only check.
- Reads the marker `addons` field; older markers without it default to no
  touched addon. Reads `touch_core` and `touch_sync`; an older `core` marker
  lacking both defaults to `touch_core` so retest keeps running and wording
  stays class-based.
- Sets `merge-gate` pending, then success or failure, and posts a bot comment.
- Fails if `main` advances during the retest.

## PR Merge Gate On Main Advance (`pr-main-stale.yml`)

- Trigger: `push` to `main`.
- Marks `merge-gate` failure on every open PR head, with description that
  `main` advanced and a rerun is required.

## PR Post-Merge Keep-Up Issue (`pr-keep-up.yml`)

- Trigger: `pull_request_target` on `closed` for merged PRs.
- Reads the latest bot marker and validates its `head` matches the merged head.
- When a core PR passed with exactly one app failing, creates or appends to
  `[Keep-up forked]` or `[Keep-up Shiori]`.

## PR Format Check (`pr-format.yml`)

- Trigger: `pull_request_target` on `opened`, `edited`, `reopened`,
  `ready_for_review`. It never checks out PR code and only calls the GitHub
  API.
- Reads the PR body with `jq` and treats it as standard when a line matches
  `^##[[:space:]]+What this changes[[:space:]]*$`. Only that heading is
  required; deleting the UI or Shiori sections, or leaving scope checkboxes
  unticked, stays standard.
- Nonstandard: creates the `nonstandard-pr-format` label if missing, adds it
  to the PR, and posts a bot comment carrying the hidden marker
  `<!-- mangayomi-pr-format-bot:v1 -->`. An existing marker comment from
  `github-actions[bot]` is updated in place and duplicates are deleted.
- Standard again: removes the label if present and deletes every bot comment
  carrying the marker.

## Merge gate and ruleset

- Repository ruleset requires the `merge-gate` status check, with no strict
  "up to date with base" requirement.
- Gate description strings include: `PR checks running`,
  `maintainer retest running`, `PR checks failed; see bot comment`,
  `PR checks passed on main <short-sha>`, `PR retest passed on main <short-sha>`,
  `PR out of date with main; maintainer retest required`,
  `main advanced during test; retest required`, and
  `no app or core changes; allowed to merge`.
- Direct pushes are possible only through organization admin bypass.

## GitHub Actions event policy

- Public repositories block `pull_request_target` by default.
- The repository Actions policy `Allow PR automation triggers` allows
  `pull_request_target` only for `.github/workflows/pr.yml`,
  `.github/workflows/pr-keep-up.yml`, and
  `.github/workflows/pr-format.yml`.
- Any new workflow using `pull_request_target` must be added to that policy.

## Bot comment marker

Bot comments end with a hidden HTML comment:

`<!-- mangayomi-pr-bot:v1:{json} -->`

The JSON has `version`, `kind`, `mode`, `head`, `main`, `class`, `apps`,
`addons`, `touch_core`, `touch_sync`, `result`, `failing_apps`, `passed_apps`,
`addon_result`, `out_of_date`, `extra_paths`, `workflows_touched`, and
`warnings`. `apps`, `failing_apps`, and `passed_apps` cover apps only;
`addons` lists touched addon directory names and `addon_result` is `pass` or
`fail` for the sync server check. `touch_core` and `touch_sync` say whether
`mangayomi-core` and either shared sync package were touched. Older markers
lacking `addons`/`addon_result`/`touch_core`/`touch_sync` are read with
defaults (no touched addon, no addon failure; `core` class falls back to
`touch_core`). Retest and keep-up read the latest marker from
`github-actions` comments.

## Maintainer commands

- Comment `/retest` on an open PR, or
- Actions -> PR Maintainer Retest -> Run workflow with `pr_number`.

No UI button exists for retesting.
