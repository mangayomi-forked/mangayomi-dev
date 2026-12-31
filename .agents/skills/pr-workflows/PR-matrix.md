# PR gate matrix

Exact behaviour of `.github/workflows/pr.yml` (PR Contribution Check) and
`.github/workflows/pr-retest.yml` (PR Maintainer Retest), for every
combination of touched parts. The hidden comment marker is
`<!-- mangayomi-pr-bot:v1:{...} -->` (version stays 1).

## Classification

Effective diff = merge-base(main, PR head)..PR head. Files under `apps/`,
`packages/` and `.github/workflows/` are classified; everything else is an
extra file (warning).

| Touched path | Flag | Class |
| --- | --- | --- |
| `packages/mangayomi-core/**` | `touch_core` | `core` |
| `packages/mangayomi_sync/**` or `packages/mangayomi_sync_host/**` | `touch_sync` | `core` |
| `apps/mangayomi-f/**` | `touch_forked` | `ui` if no core/sync |
| `apps/mangayomi-f-shiori/**` | `touch_shiori` | `ui` if no core/sync |
| `apps/addons/<name>/**` | `touch_addon` + `addons` | `addon` if nothing above |
| anything else (root files, `.github/workflows/*`) | extra file / workflow warning | `other` if nothing above |

Precedence: `core` > `ui` > `addon` > `other`. Addon directories are
collected in `addons` (e.g. `mangayomi-sync-server`).

Jobs run:

| Class | Jobs |
| --- | --- |
| `core` | core check, forked check, shiori check, sync server check |
| `ui` | touched app check(s); plus sync server check when `touch_addon` |
| `addon` | sync server check |
| `other` | merge only (no CI job) |

## PR comment and gate

Comment = message line, then (if any) a blank line and the warnings, then the
marker. Failure details use the form
`<component> [<failed stages>] (<up to 3 failing test names>)`; components
are `mangayomi-core`, `mangayomi-f`, `mangayomi-f-shiori`, `sync server check`.
Sync server stages: `sync pub get`, `sync analyze`, `sync test`,
`sync host test`, `native build`, `addon pub get`, `addon analyze`,
`addon test`, `boundary guard`, `merge`.

### Core class (`touch_core` or `touch_sync`)

Subject (`component_subject`) is built from all touched parts in this order:
`mangayomi-core`, `shared sync packages`, `mangayomi-f`, `mangayomi-f-shiori`,
`sync server`.

- core only: `core change`
- one other part: `<part> change`, e.g. `shared sync packages change`
- several parts: `changes to a, b and c`

Message branch order (first matching condition wins). "result" is `pass` only
when the core check passed, the sync server check passed, and not both app
checks failed; a failed sync server check always makes `result` = `fail`, so it
never reaches the pass rows.

| Branch condition | Message | Gate |
| --- | --- | --- |
| main advanced | `This change that includes <subject> is failing on main advanced during test; retest required` | failure `main advanced during test; retest required` |
| result pass, exactly one app failed (core and sync server passed) | `This change that includes <subject> passes on <pass app>, fails on <fail app>. This is allowed, as we do not expect people to maintain all UI. After PR is merged, a Github Issue will be created so other UI will be aware of requirement to change.` | success (keep-up issue on merge) |
| result pass, both apps passed (core and sync server passed) | `This change that includes <subject> passes on <head>, allow to merge on <main>` | success `PR checks passed on main <12-char sha>` |
| result fail, core and sync server passed, both apps failed | `This change that includes <subject> will likely not work with either mangayomi-f nor mangayomi-f-shiori, please at least ensure one of them passes ci` | failure `PR checks failed; see bot comment` |
| result fail, any other case | `This change that includes <subject> is failing on <details joined with "; ">`; details cover every failed component (core check failed, sync server check failed, `mangayomi-f` failed, `mangayomi-f-shiori` failed) in that order, each as `failure_detail` output | failure |
| result fail, no failure detail collected | `This change that includes <subject> is failing on unknown failure` | failure |

Pass requires: core check passed, sync server check passed, and not both app
checks failed. One app failing is allowed. If the PR is behind main (not up
to date) the message is the pass message but the gate is failure
`PR out of date with main; maintainer retest required`.

### UI class (`ui`, no core/sync)

`ui_apps_phrase`: `mangayomi-f & mangayomi-f-shiori` (both), `mangayomi-f`,
or `mangayomi-f-shiori`.

`ui_fail_prefix`:
- addon touched: `This is a UI-side only change for the <apps> apps and the sync server`
- both apps touched, no addon: `This is a UI-side only change for the mangayomi-f & mangayomi-f-shiori apps`
- otherwise: `This is a UI-side only change`

| Case | Message | Gate |
| --- | --- | --- |
| main advanced | `<prefix>, ci failed at main advanced during test; retest required` | failure `main advanced during test; retest required` |
| pass, no addon | `This is a UI-side only change for the <apps> apps, run successful on <head>. possible to merge on <main>` | success |
| pass, addon touched | `This is a UI-side only change for the <apps> apps, run successful on <head>. possible to merge on <main>, sync server check passed` | success |
| fail | `<prefix>, ci failed at <fail details joined with "; ">` (includes app detail(s) and, if touched, `sync server check [...]` detail) | failure |

Pass requires every touched app check passed, plus the sync server check when
touched. Out of date: same rules as core (pass message, gate failure
`PR out of date with main; maintainer retest required`).

### Addon class (`addon`)

| Case | Message | Gate |
| --- | --- | --- |
| main advanced | `This is a sync server change, ci failed at main advanced during test; retest required` | failure `main advanced during test; retest required` |
| pass | `This is a sync server change, run successful on <head>. possible to merge on <main>` | success |
| fail | `This is a sync server change, ci failed at <sync server detail>` | failure |

Pass requires the sync server check passed. Out of date as above.

### Other class (`other`)

Message is empty (only warnings and marker, when any). Gate: success
`no app or core changes; allowed to merge` when the PR is up to date with
main; otherwise failure `PR out of date with main or main advanced; retest
required`.

### Gate descriptions (pr.yml)

- `PR checks passed on main <12-char sha>` (success)
- `PR out of date with main; maintainer retest required` (failure)
- `main advanced during test; retest required` (failure)
- `PR checks failed; see bot comment` (failure)
- `no app or core changes; allowed to merge` (success, other)

## Retest (`pr-retest.yml`)

Triggered by `/retest` comment or `workflow_dispatch`. Only open PRs; reads
the latest bot marker and requires its `head` to equal the PR head. Old
markers without `touch_core`/`touch_sync` still work: with `class=core` and
both missing, `touch_core` is treated as `true` (old core wording). A marker
with `class=addon` and an empty `addons` list is refused with
`previous bot result has no touched addon; push a commit first`.

Jobs per class: `core` runs core, forked, shiori and sync server; `ui` runs
touched apps and sync server when `addons` is non-empty; `addon` runs sync
server only; `other` runs the merge check only.

Messages are the same templates as `pr.yml` for `core`, `ui` and `addon`
(including the pass text), with the `main advanced` lines when main moved
during the run. For `other`: pass `the PR still works on commit <head>
possible to merge on <main>`, fail empty.

Gate:

- pass: `PR retest passed on main <12-char sha>` (success)
- main advanced: `main advanced during test; retest required` (failure)
- other failure: `PR merge check failed; retest required` (failure)
- any other failure: `PR retest failed; see bot comment` (failure)

## Marker fields

`version:1`, `kind`, `mode` (`pr` or `retest`), `head`, `main`, `class`,
`apps`, `addons`, `touch_core`, `touch_sync`, `result`
(`pass`/`fail`/`other`), `failing_apps`, `passed_apps`, `addon_result`
(`pass`/`fail`), `out_of_date`, `extra_paths`, `workflows_touched`,
`warnings`.

## Related workflows

- `pr-main-stale.yml`: on push to main, marks `merge-gate` failure on every
  open PR head (`main advanced ...`).
- `pr-keep-up.yml`: on merged PR, core PR with exactly one app failing
  opens/updates `[Keep-up forked]` or `[Keep-up Shiori]` from the marker.
- `pr-format.yml`: requires a `## What this changes` heading in the PR body;
  labels `nonstandard-pr-format` and posts a marker comment otherwise.
- Warnings are posted for extra files (not under `apps/*/`, `packages/*/`,
  `.github/workflows/`) and for workflow-file touches. Addon paths do not
  produce the extra-file warning.
