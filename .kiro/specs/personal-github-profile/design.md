# Design Document

## Overview

This design finishes the curation of Massimo Selvi's personal GitHub profile from the state the account is in on 2026-12-14. The deliverables are Markdown, Bash, TSV, and YAML. There is no application code and no build step.

Key decisions:

- **Keep the hub.** `massimoselvi/.github` already holds the community health files, issue forms, label catalog, docs, and CI. The earlier plan to strip it is dropped. The only changes are small alignment fixes and a new `scripts/` folder.
- **Scripts live in the hub, data lives in a TSV.** macOS ships Bash 3.2 without associative arrays, so metadata sits in `scripts/repo-metadata.tsv`. The same file is easy to test.
- **Scripts are safe to re-run.** Both scripts support `--dry-run`, read live state through `gh`, and skip work that is already done.
- **Writes to GitHub need confirmation.** Tasks that change live repositories run a dry run first and wait for the owner to confirm.
- **Hub changes go through pull requests.** `main` receives every change through a pull request, as in the history of the repository.

## Current State

| Area | State on 2026-12-14 | Work left |
| --- | --- | --- |
| Profile_README | Headline, bio, stack badges, role line, links. No Stats_Card, Activity_Graph, or featured projects | Add three sections |
| Profile_Workflow | The Profile_Repo has no workflow | Create it |
| Stale_Repos | Five archived. `lerna-monorepo-starter-kit` is active and pinned | Archive it, unpin it, drop it from label sync targets |
| Metadata_Targets | 13 repositories. 7 lack a description. None has topics | Run the Metadata_Script |
| Showcase_Repos | None exist | Create four |
| Pinned repositories | `awesome-aws-amplify`, `awesome-aws-appsync`, `aws-cognito-attributes`, `aws-lambda-golang-todo-app`, `lerna-monorepo-starter-kit` | Replace with 4 to 6, at least 3 Showcase_Repos |
| Community_Health_Repo | Complete. `label-sync-targets.yml` and `README.md` name `aws-cdk-lambda-cron`, which is now private. `docs/scope.md` records a conflict with the old spec | Fix both |

## Architecture

```mermaid
flowchart LR
  subgraph Hub["massimoselvi/.github (public)"]
    S[scripts/]
    D[scripts/repo-metadata.tsv]
    DOC[docs/scope.md]
    LS[.github/label-sync-targets.yml]
  end
  subgraph Profile["massimoselvi/massimoselvi"]
    R[README.md]
    W[.github/workflows/update-profile.yml]
    SVG[stats-card.svg, activity-graph.svg]
  end
  subgraph Showcase["4 new repositories"]
    A[aws-serverless-reference-architecture]
    B[ai-augmented-sdlc-playbook]
    C[laravel-to-serverless-migration]
    E[adr-rfc-templates]
  end
  GH[(GitHub API through gh)]
  S --> GH
  D --> S
  W --> SVG --> R
  R --> Showcase
  S -. pin instructions .-> GH
```

All operations are file edits committed to git, or one-shot `gh` commands run locally. There is no runtime service.

## Components and Interfaces

### 1. Profile README (Profile_Repo `README.md`)

Existing sections stay. Three sections are added after the stack section:

| Section | Content |
| --- | --- |
| Stats | `![stats](stats-card.svg)` from the file the Profile_Workflow commits |
| Activity | `![activity](activity-graph.svg)` from the file the Profile_Workflow commits |
| Featured projects | A list of the pinned Showcase_Repos with one-line descriptions |

Referencing the committed SVG files, not the live service URLs, ties the README to what the workflow refreshes (Requirement 6.4) and keeps a failed fetch from breaking the page (Requirement 6.5).

### 2. Metadata_Script and data file

`scripts/repo-metadata.tsv`, one row per Metadata_Target, tab separated:

```
repo<TAB>description<TAB>topic1,topic2,...
```

`scripts/update-repo-metadata.sh [--dry-run]`:

1. Read the TSV line by line. Skip blank lines and lines that start with `#`.
2. For each repository, read the live state with `gh repo view massimoselvi/<repo> --json description,repositoryTopics`.
3. Build the `gh repo edit` arguments. Add `--description` only when the live description is empty. Add `--add-topic` only when the live topic list is empty.
4. In dry-run mode, print the command and do not run it.
5. If a call fails, print `WARN: <repo>: <reason>` to stderr and continue. Exit non-zero at the end if any repository failed.

The script uses no associative arrays and runs on Bash 3.2 and later. It does not use `set -e`, so one failure does not stop the loop.

### 3. Archive_Script

`scripts/archive-stale-repos.sh [--dry-run]` holds the six names in an indexed array.

For each repository it reads `gh repo view massimoselvi/<repo> --json isArchived -q .isArchived`:

- `true`: print `SKIP: <repo> already archived`.
- `false`: run `gh repo archive massimoselvi/<repo> --yes`, or print the command in dry-run mode.
- A failure writes `ERROR: <repo>: <reason>` to stderr and the loop continues.

### 4. Pin_Guide

`scripts/pin-repos.sh` prints instructions. GitHub exposes no stable API to set pinned items, so the owner pins in the profile UI. The script prints the target list (at least 3 Showcase_Repos plus up to 3 others, none archived). It reads the current pins with the GraphQL query `user(login:"massimoselvi"){pinnedItems(first:6)}` and prints which repositories to add and which to remove.

### 5. Showcase repositories

Each repository is created with `gh repo create massimoselvi/<name> --public --description "<text>"`, cloned, scaffolded, and pushed. If the repository already exists, the task skips creation and scaffolds into the existing clone.

Every README follows one structure:

1. Title, then a one-line purpose statement as the first content line
2. `<!-- CI badge: add after setting up GitHub Actions -->`
3. `## Table of Contents`
4. `## Overview`
5. `## Getting Started` (placeholder)

Layouts:

```
aws-serverless-reference-architecture/
  README.md  LICENSE
  docs/adr/001-event-driven-design.md  docs/adr/002-cdk-over-cloudformation.md
  infrastructure/lib/.gitkeep  infrastructure/bin/.gitkeep
  diagrams/architecture.mmd

ai-augmented-sdlc-playbook/
  README.md  LICENSE
  docs/prompt-patterns/{code-review,architecture-decision}.md
  docs/governance/{adoption-guidelines,risk-assessment}.md
  docs/tool-evaluation/evaluation-criteria.md

laravel-to-serverless-migration/
  README.md  LICENSE
  docs/patterns/{monolith-to-lambda,queue-to-sqs,scheduled-tasks-to-eventbridge}.md
  docs/diagrams/before-after.mmd
  infrastructure/examples/.gitkeep

adr-rfc-templates/
  README.md  LICENSE
  templates/{adr-template,rfc-template}.md
  examples/{adr-001-use-event-driven-architecture,adr-002-adopt-cdk-for-infrastructure,rfc-001-api-versioning-strategy}.md
```

### 6. Community_Health_Repo alignment

- `.github/label-sync-targets.yml`: remove `aws-cdk-lambda-cron` (private) and, after archival, `lerna-monorepo-starter-kit`. Update the "Last reviewed" line.
- `README.md`: replace the `aws-cdk-lambda-cron` example in "Verify after a change" with a public repository, for example `seatlock`.
- `docs/scope.md`: add a `scripts/` row to the layout table, and replace the section "Conflict with the Kiro specification" with a short note that the specification matches the repository as of 2026-12-14.
- No `profile/README.md`, no `workflow-templates/`.

### 7. Profile_Workflow

`.github/workflows/update-profile.yml` in the Profile_Repo:

```yaml
name: Update Profile Stats

on:
  schedule:
    - cron: '0 6 * * *'
  workflow_dispatch:

permissions:
  contents: write

jobs:
  update-stats:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@<pinned SHA>  # same pinned version as the hub workflows
        with:
          persist-credentials: true

      - name: Fetch stats card and activity graph
        run: |
          set -euo pipefail
          curl -sSf -o stats-card.svg.new \
            "https://github-readme-stats.vercel.app/api?username=massimoselvi&show_icons=true"
          curl -sSf -o activity-graph.svg.new \
            "https://github-readme-activity-graph.vercel.app/graph?username=massimoselvi"
          mv stats-card.svg.new stats-card.svg
          mv activity-graph.svg.new activity-graph.svg

      - name: Commit if changed
        run: |
          git config user.name "github-actions[bot]"
          git config user.email "github-actions[bot]@users.noreply.github.com"
          if git diff --quiet -- stats-card.svg activity-graph.svg; then
            echo "No changes"
          else
            git add stats-card.svg activity-graph.svg
            git commit -m "chore: update profile stats [skip ci]"
            git push
          fi
```

Decisions:

- Download to `.new` files and rename only after both fetches succeed. A failed fetch leaves the committed files untouched (Requirement 6.5). With `set -e`, the failing `curl` stops the step before any `mv`.
- Only the two SVG files are staged, so unrelated files never enter the commit.
- A new, untracked file makes `git diff --quiet` report no change on the first run. The first commit of the two SVG files happens by hand in task 8.2. After that, `git diff` sees changes.
- The Profile_Repo has no required check known to this spec. If it adds one, drop `[skip ci]` from the commit message and follow the docs-only rules in `docs/adoption.md` of the Community_Health_Repo.

## Data Models

No runtime data. State is Markdown and YAML files in git, plus repository metadata and archive flags in GitHub.

Metadata TSV row constraints:

| Field | Constraint |
| --- | --- |
| `repo` | One of the 13 Metadata_Targets, unique in the file |
| `description` | Non-empty, at most 350 characters, no tab characters |
| `topics` | 2 to 6 comma-separated values, each matching `^[a-z0-9][a-z0-9-]{0,49}$` |

## Error Handling

| Scenario | Handling |
| --- | --- |
| `gh repo edit` fails for one repository | Warn on stderr, continue, exit non-zero at the end |
| `gh repo view` fails | Treat as a failure of that repository, same as above |
| `gh repo archive` fails | Write the error to stderr, continue |
| Repository already archived | Print `SKIP`, continue |
| Showcase repository already exists | Skip `gh repo create` and scaffold into the clone |
| Stats or graph URL fails in the workflow | `curl -f` fails the step, no `mv`, committed files stay |
| `git push` fails in the workflow | Workflow fails, committed content stays |
| A private repository name appears in a hub file | The grep check in task 2.1 fails the review |

## Testing Strategy

Property-based testing in the strict sense (random input generation) does not fit shell scripts and static documents. The two correctness properties below are universal statements over a finite, known set of files. They run as shell checks that iterate every row or every repository. Each check is repeatable and fails with the offending row or repository.

Property tests (shell, iterate all entries):

- Property 1 over every row of `scripts/repo-metadata.tsv`
- Property 2 over every Showcase_Repo README

Example-based checks (scripted or manual):

- Profile_README sections and the headline (Requirement 1)
- Metadata TSV covers exactly the 13 Metadata_Targets (Requirement 2.4)
- Archive_Script target list equals the six Stale_Repos (Requirement 4.1)
- Hub retains required files and omits `profile/README.md` and `workflow-templates/` (Requirement 5.1, 5.2)
- No private repository name in the hub, checked by comparing `gh repo list massimoselvi --visibility private` against `grep` over the hub files (Requirement 5.3)
- Workflow YAML has a cron entry, `workflow_dispatch`, and a conditional commit (Requirement 6.1 to 6.3)
- Pins, checked with the GraphQL query once after the owner pins (Requirement 3.5)

Edge-case tests (stubbed `gh` and `curl` placed first on `PATH`):

- Metadata_Script keeps an existing description and continues after a failure (Requirement 2.3, 2.6)
- Archive_Script skips an archived repository and continues after a failure (Requirement 4.3, 4.5)
- Workflow fetch step leaves the committed files unchanged when `curl` fails (Requirement 6.5)

Integration checks (manual, once, after owner confirmation):

- Dry run, then real run of both scripts, then verify on GitHub
- Manual `workflow_dispatch` of the Profile_Workflow

The hub's `Validate` workflow parses every YAML file under `.github/`. Run it through the pull request that carries the hub changes.

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system. Properties bridge human-readable requirements and machine-verifiable checks.*

### Property 1: Topic tag count within bounds

*For any* row in `scripts/repo-metadata.tsv`, the number of topic tags SHALL be between 2 and 6 inclusive, and each tag SHALL match `^[a-z0-9][a-z0-9-]{0,49}$`.

**Validates: Requirements 2.2**

### Property 2: Showcase README structural completeness

*For any* Showcase_Repo, its README SHALL have a non-empty one-line purpose statement as the first content line after the title, a CI badge placeholder comment, and a table of contents heading.

**Validates: Requirements 3.6**

Implementation of each property: a shell check run for at least every row or repository in the data set. Because the input sets are finite and small (13 rows, 4 repositories), full enumeration replaces random generation, and every element is checked on every run.
