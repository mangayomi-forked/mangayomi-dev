---
name: pr-workflows
description: Use when changing, debugging, or explaining the PR merge-gate workflows, bot comment marker, retest/keep-up behavior, or GitHub Actions trigger policy in this repository. Full documentation is in `.agents/skills/pr-workflows/PR-matrix.md`.
---
A full matrix is defined in `.agents/skills/pr-workflows/PR-matrix.md`.

# PR workflows

The PR gate is the workflows `pr.yml`, `pr-retest.yml`, `pr-format.yml`,
`pr-keep-up.yml` and `pr-main-stale.yml` plus one repository ruleset. All share
the `merge-gate` commit status.

Classification, jobs per class, exact bot messages, retest behaviour, marker
fields, warnings and gate descriptions are in `PR-matrix.md`. Do not repeat
them here.

## Rules not covered by the matrix

- Repository ruleset requires the `merge-gate` status check, with no strict
  "up to date with base" requirement. Direct pushes are possible only through
  organization admin bypass.
- Public repositories block `pull_request_target` by default. The repository
  Actions policy `Allow PR automation triggers` allows it only for
  `.github/workflows/pr.yml`, `.github/workflows/pr-keep-up.yml` and
  `.github/workflows/pr-format.yml`. Any new workflow using
  `pull_request_target` must be added to that policy.
- Format check details: reads the PR body with `jq`; standard when a line
  matches `^##[[:space:]]+What this changes[[:space:]]*$`. Only that heading
  is required; deleting the UI or Shiori sections, or leaving scope checkboxes
  unticked, stays standard. Nonstandard: creates/uses the label
  `nonstandard-pr-format` and posts a comment carrying
  `<!-- mangayomi-pr-format-bot:v1 -->` (updated in place, duplicates
  deleted). Standard again: removes the label and deletes that comment.
- Maintainer retest: comment `/retest` on an open PR, or Actions -> PR
  Maintainer Retest -> Run workflow with `pr_number`. No UI button exists.
- `pr-retest.yml` may be started by `workflow_dispatch` with required
  `pr_number`, or by an `issue_comment` starting with `/retest` from an
  owner/member/collaborator or a user with write/admin permission; bots are
  ignored.
