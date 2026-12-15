# Adoption

This document shows how each default from `massimoselvi/.github` reaches a personal repository, what each repository must do itself, and how content shared with the organization repository stays in sync.

## Adoption matrix

| Default | How it reaches a repository | Action in each repository | How to override |
| --- | --- | --- | --- |
| `ACCESSIBILITY.md` | Inherited | None | Add an own `ACCESSIBILITY.md` with the known barriers of the project |
| `CODE_OF_CONDUCT.md` | Inherited | None | Add an own `CODE_OF_CONDUCT.md` |
| `CONTRIBUTING.md` | Inherited | None | Add an own `CONTRIBUTING.md` |
| `SECURITY.md` | Inherited | Turn on private vulnerability reporting (public repositories) | Add an own `SECURITY.md` |
| `SUPPORT.md` | Inherited | None | Add an own `SUPPORT.md` |
| Pull request template | Inherited | None | Add an own `.github/pull_request_template.md` |
| Issue forms and chooser | Inherited | Create the labels that the forms use, until the label sync runs | Add any file to `.github/ISSUE_TEMPLATE/`. This replaces the whole default set |
| Labels | Not inherited | Label sync, when it is available | Remove the repository from `.github/label-sync-targets.yml` |
| Security baseline | Not inherited | Apply [security-baseline.md](security-baseline.md) by hand | Record the exception in the ClickUp task, not in a public file |
| `CODEOWNERS` | Not inherited | Add `* @massimoselvi` | Not applicable |
| `LICENSE` | Not inherited. GitHub has no default license file | Add an own `LICENSE` | Not applicable |
| `.github/dependabot.yml` | Not inherited | Add one per repository | Not applicable |
| Workflows | Not inherited | Add them per repository, or call a reusable workflow | Not applicable |
| Claude code review | Not inherited. A reusable workflow | Add a caller workflow, the secret, and the Claude GitHub App. See [Claude code review](#claude-code-review) | Add an own review workflow instead of the caller |
| Docs-only skip | Not inherited. Reusable workflows (`changes.yml`, `reset-skip-ci.yml`) | Call them from each workflow with a required check, and create the `skip-ci` label. See [Docs-only pull requests](#docs-only-pull-requests) | Pass own `docs-paths` |

An own file replaces the default completely. GitHub does not merge an own file with the default.

## Claude code review

`.github/workflows/claude-code-review.yml` is a reusable workflow. A repository calls it with this file, `.github/workflows/claude-code-review.yml`:

```yaml
name: Claude Code Review

on:
  pull_request:
    types: [opened, synchronize, ready_for_review, reopened, labeled, unlabeled]

# A different group from the called workflow, so the two never wait for each other.
# A change of a label other than `skip-ci` gets its own group, so it never cancels a review.
concurrency:
  group: claude-review-caller-${{ github.event.pull_request.number }}${{ (github.event.action == 'labeled' || github.event.action == 'unlabeled') && github.event.label.name != 'skip-ci' && format('-{0}', github.run_id) || '' }}
  cancel-in-progress: true

jobs:
  review:
    uses: massimoselvi/.github/.github/workflows/claude-code-review.yml@main
    # A called workflow cannot get more permissions than the caller grants.
    permissions:
      contents: read
      pull-requests: read
      issues: read
      id-token: write
    secrets:
      CLAUDE_CODE_OAUTH_TOKEN: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}
```

Each calling repository also needs:

1. The `CLAUDE_CODE_OAUTH_TOKEN` repository secret. Create the token with `claude setup-token`. `secrets: inherit` is documented for organizations and enterprises, so pass the secret by name.
2. The Claude Code GitHub App, installed on the repository.

Rules:

- The required check name in the calling repository is `review / claude-review`, with the job ID `review`. A different job ID changes the check name and breaks a required check.
- `@main` applies each change of this workflow to every caller at once. To control updates, pin a commit SHA. Dependabot then updates the SHA only if the calling repository has a `github-actions` entry in `.github/dependabot.yml`.
- The pull request that adds the caller is not reviewed. The action compares the caller file with the default branch of the calling repository, and the caller is not there yet (see [security-baseline.md](security-baseline.md)). The check reports success, and the log shows "Workflow validation failed". Confirmed on 2026-11-24. Review that pull request by hand.
- Not confirmed yet: whether a change to the reusable workflow in this repository also makes callers skip the review until they match. Check the first caller pull request after the next change to `.github/workflows/claude-code-review.yml`, and update this line.
- The first run needs the Claude Code GitHub App on the calling repository. Without it, the job fails with "Claude Code is not installed on this repository".
- The review skips docs-only pull requests and pull requests with the `skip-ci` label. The label applies to the commit it was added on, so a new push is reviewed. The check reports success. The caller also shows a `review / changes` check. Do not require it.

## Docs-only pull requests

A pull request that changes only docs merges without the full CI. The required checks still report, so the ruleset does not block the merge.

Rules:

- Do not use `[skip ci]`, `paths-ignore`, or `paths` on a workflow with a required check. A skipped workflow never reports, and the check stays **Pending**.
- Skip the job with `if:`. A job skipped with `if:` reports success.
- Never skip secret scanning (Gitleaks). Secrets can be in docs.
- Do not rename a required check. A new name needs a ruleset change.

`.github/workflows/changes.yml` is a reusable workflow. Its output `code` is `'true'` when a changed file is outside the docs paths. It is always `'true'` on events other than `pull_request`. The default docs paths are `docs/**`, `**/*.md`, `LICENSE`, `.github/ISSUE_TEMPLATE/**`, and `.vscode/**`.

A site that builds pages from Markdown (for example Astro content collections) must not use the default. With `**/*.md`, a change to a page skips the build. Pass `docs-paths` with narrower globs, for example `**/README.md` and `**/AGENTS.md` instead of `**/*.md`.

`.github/workflows/reset-skip-ci.yml` is a reusable workflow. It removes the `skip-ci` label when a new commit is pushed to the pull request.

A new project uses it in `.github/workflows/ci.yml`:

```yaml
name: CI

on:
  pull_request:
    branches: [main]
    # labeled/unlabeled: adding or removing `skip-ci` re-evaluates the checks.
    types: [opened, synchronize, reopened, labeled, unlabeled]
  push:
    branches: [main]

permissions:
  contents: read

jobs:
  changes:
    uses: massimoselvi/.github/.github/workflows/changes.yml@main
    permissions:
      contents: read
      pull-requests: read
    # To add a path, copy the default list of changes.yml and append it:
    # with:
    #   docs-paths: |
    #     docs/**
    #     ...

  reset-skip-ci:
    uses: massimoselvi/.github/.github/workflows/reset-skip-ci.yml@main
    permissions:
      pull-requests: write

  build:
    name: Build # The required check name. Do not change it.
    needs: changes
    # Runs when `changes` fails, so a broken filter never skips CI.
    # Keep the skip-ci expression the same as in the claude-code-review.yml job of massimoselvi/.github.
    # `skip-ci` applies to the commit it was added on: a new push (synchronize) or a reopen runs the build.
    if: ${{ !cancelled() && (needs.changes.result != 'success' || needs.changes.outputs.code == 'true') && !(github.event.action != 'synchronize' && github.event.action != 'reopened' && contains(github.event.pull_request.labels.*.name, 'skip-ci')) }}
    runs-on: ubuntu-latest
    steps:
      - run: echo "build and test"
```

Each repository also needs:

1. The `skip-ci` label. The label sync creates it from `.github/labels.yml`. Until the sync runs, create it by hand:
   `gh label create skip-ci --repo massimoselvi/<repository> --color fbca04 --description "Maintainer override. Skips the CI jobs for the current commit. Gitleaks still runs"`
2. Gitleaks without a filter. Call `.github/workflows/gitleaks.yml` as it is.

Rules:

- Add `skip-ci` only to a pull request that changes non-code files outside the docs paths. A skipped job means "not run", not "passed".
- `skip-ci` applies to the commit it was added on. A new push or a reopen runs CI, and `reset-skip-ci` removes the label. A reopen counts because GitHub sends no `synchronize` for pushes to a closed pull request. To skip the new commit too, add the label again. Without this rule, a code push to a labelled pull request merges with no CI.
- Do not make `reset-skip-ci / Remove skip-ci on new commits` a required check. It runs only when it removes the label.
- Wrap the `if:` in `${{ }}`. In YAML, a value that starts with `!` is a tag.
- `needs.changes.result != 'success'` is the safety net. Without it, a failed `changes` job skips every job that needs it, and the pull request merges with no CI.
- Do not make `changes / changes` a required check. It is not a quality gate.

## Shared content with the organization repository

The organization configuration lives in `Cell-V/.github` (ClickUp task "Implement the .github repository as the organization configuration hub"). Some content is shared. Each shared item has one source of truth.

| Item | Source of truth | Copy in the other repository |
| --- | --- | --- |
| Label tooling (TypeScript) | `Cell-V/.github` | None. The personal sync calls it. It is never copied here |
| Label catalog schema | `Cell-V/.github` | `.github/labels.yml` here follows it. The personal catalog content stays personal |
| Contributor Covenant text | contributor-covenant.org, version 2.1 | Both repositories use the published text. Only the enforcement contact differs |
| Policy structure (`SECURITY.md`, `SUPPORT.md`, `CONTRIBUTING.md`, `ACCESSIBILITY.md`) | `massimoselvi/.github` until the organization adds its own | The organization adapts it. Contacts and response targets stay separate |
| Issue form fields | `massimoselvi/.github` until the organization adds its own | The organization adapts it. Labels follow each catalog |

Never share between the two repositories: targets, credentials, secrets, contact routes, or repository names.

### Keep shared content in sync

1. When a pull request changes a shared item in its source of truth, the author opens an issue in the other repository with a link to the pull request.
2. The other repository adopts the change, adapts it, or records why it does not apply. Close the issue with that decision.
3. Review the table above in each review of [security-baseline.md](security-baseline.md), every six months.

Last sync review: 2026-11-21. `Cell-V/.github` contains only `.gitignore`, so nothing was synced.

## Issues at the audit

The task description of 2026-11-20 noted one open issue in `massimoselvi/.github`. On 2026-11-21 the repository had no open or closed issues (`gh issue list --state all` returned none). No decision was necessary.
