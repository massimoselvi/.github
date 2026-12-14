# Implementation Plan: Personal GitHub Profile

## Overview

Finish the curation of Massimo Selvi's GitHub profile from the state of 2026-12-14. The hub `massimoselvi/.github` is kept as it is, with two small fixes and a new `scripts/` folder. Remaining work: repo metadata, archiving `lerna-monorepo-starter-kit`, four showcase repositories, new profile README sections, pinning, and the profile automation workflow. All work is Markdown, Bash, TSV, and YAML.

## Tasks

- [ ] 1. Profile README baseline
  - [x] 1.1 Write the base Profile README (massimoselvi/massimoselvi/README.md)
    - Already delivered: headline, bio, stack badges, role line at f.technology, LinkedIn and f.technology links
    - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 1.6_

- [ ] 2. Community health hub alignment (workspace: `massimoselvi/.github`)
  - [ ] 2.1 Remove the private repository name from the hub
    - Remove `aws-cdk-lambda-cron` (now private) from `.github/label-sync-targets.yml` and update its "Last reviewed" line
    - Replace the `aws-cdk-lambda-cron` example in `README.md` ("Verify after a change") with the public repository `seatlock`
    - Confirm with `gh repo list massimoselvi --visibility private --json name` and `grep` that no private repository name remains in the hub
    - Work on a branch and open a pull request
    - _Requirements: 5.3, 5.6_

  - [ ] 2.2 Align `docs/scope.md` with the specification
    - Add a `scripts/` row to the repository layout table (repository management scripts, not inherited)
    - Replace the section "Conflict with the Kiro specification" with a note that the specification matches the repository as of 2026-12-14
    - Confirm `profile/README.md` and `workflow-templates/` are absent
    - _Requirements: 5.1, 5.2, 5.4, 5.5_

- [ ] 3. Repository management scripts (workspace: `massimoselvi/.github`)
  - [ ] 3.1 Create the metadata data file and script
    - Create `scripts/repo-metadata.tsv` with one row per Metadata_Target: `.github`, `massimoselvi`, `massimoselvi.github.io`, `aws-lambda-golang-todo-app`, `serverless-todo-api-go`, `pnpm-monorepo-starter-kit`, `seatlock`, `django_official_tutorial`, `so-elegant`, `iView`, `iView-first`, `vue-playground`, `TravisCI-test`
    - Each row has a description and 2 to 6 topics. Use only public repository names
    - Create `scripts/update-repo-metadata.sh` that reads the TSV, checks live state with `gh repo view`, sets a description only when empty, adds topics only when none exist, and supports `--dry-run`
    - Warn on stderr per failed repository, continue, and exit non-zero at the end if any failed
    - Keep it compatible with Bash 3.2 (no associative arrays) and run `chmod +x`
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5, 2.6_

  - [ ] 3.2 Create the stale repo archive script
    - Create `scripts/archive-stale-repos.sh` with the six Stale_Repos: zeit-hello-world, ImmutableModel, laravel-passport, laravel-passport-consumer, lerna-monorepo-starter-kit, multi-auth-laravel
    - Check `isArchived` first and print `SKIP` for repositories that are already archived
    - Archive the others with `gh repo archive ... --yes`, support `--dry-run`, log errors to stderr, and continue
    - Run `chmod +x`
    - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5_

  - [ ] 3.3 Write the topic count check for the metadata file
    - **Property 1: Topic tag count within bounds**
    - Create `scripts/tests/check-metadata.sh` that fails on any TSV row with fewer than 2 or more than 6 topics, or a topic that does not match `^[a-z0-9][a-z0-9-]{0,49}$`
    - Also check that the TSV lists exactly the 13 Metadata_Targets and that each description is non-empty and at most 350 characters
    - **Validates: Requirements 2.2**
    - _Requirements: 2.2, 2.4_

  - [ ]* 3.4 Write edge-case tests for both scripts with a stubbed `gh`
    - Create `scripts/tests/test-scripts.sh` that puts a fake `gh` first on `PATH`
    - Metadata_Script keeps an existing description and continues after one failing repository
    - Archive_Script skips an archived repository, continues after a failure, and targets exactly six repositories
    - _Requirements: 2.3, 2.6, 4.1, 4.3, 4.5_

- [ ] 4. Checkpoint - Verify scripts and hub changes
  - Run `bash -n` on every script, run the checks in `scripts/tests/`, and confirm the hub `Validate` workflow passes on the pull request. Ask the user if questions arise.

- [ ] 5. Apply repository changes (changes live repositories; ask the user before each real run)
  - [ ] 5.1 Dry run, then apply the metadata
    - Run `scripts/update-repo-metadata.sh --dry-run` and show the output to the user
    - After the user confirms, run it without `--dry-run`, then verify with `gh repo view` that descriptions and topics are set
    - _Requirements: 2.1, 2.2, 2.3, 2.4_

  - [ ] 5.2 Dry run, then archive lerna-monorepo-starter-kit
    - Run `scripts/archive-stale-repos.sh --dry-run` and show the output to the user
    - After the user confirms, run it without `--dry-run`. Expect five `SKIP` lines and one archive
    - _Requirements: 4.2, 4.3_

  - [ ] 5.3 Remove lerna-monorepo-starter-kit from the label sync targets
    - Edit `.github/label-sync-targets.yml` in the hub and update its "Last reviewed" line
    - Open a pull request
    - _Requirements: 4.6_

- [ ] 6. Showcase repository scaffolding (ask the user before creating each public repository)
  - [ ] 6.1 Create aws-serverless-reference-architecture
    - Run `gh repo create massimoselvi/aws-serverless-reference-architecture --public --description "..."`, or reuse the existing repository
    - Scaffold: README.md (purpose line, CI badge placeholder, table of contents, overview), LICENSE (MIT), docs/adr/ with two ADRs, infrastructure/lib/.gitkeep, infrastructure/bin/.gitkeep, diagrams/architecture.mmd
    - Commit and push the initial scaffold
    - _Requirements: 3.1, 3.6, 3.7_

  - [ ] 6.2 Create ai-augmented-sdlc-playbook
    - Run `gh repo create massimoselvi/ai-augmented-sdlc-playbook --public --description "..."`, or reuse the existing repository
    - Scaffold: README.md, LICENSE (MIT), docs/prompt-patterns/ with two documents, docs/governance/ with two documents, docs/tool-evaluation/evaluation-criteria.md
    - Commit and push the initial scaffold
    - _Requirements: 3.2, 3.6, 3.7_

  - [ ] 6.3 Create laravel-to-serverless-migration
    - Run `gh repo create massimoselvi/laravel-to-serverless-migration --public --description "..."`, or reuse the existing repository
    - Scaffold: README.md, LICENSE (MIT), docs/patterns/ with three pattern documents, docs/diagrams/before-after.mmd, infrastructure/examples/.gitkeep
    - Commit and push the initial scaffold
    - _Requirements: 3.3, 3.6, 3.7_

  - [ ] 6.4 Create adr-rfc-templates
    - Run `gh repo create massimoselvi/adr-rfc-templates --public --description "..."`, or reuse the existing repository
    - Scaffold: README.md (with a process explanation), LICENSE (MIT), templates/adr-template.md, templates/rfc-template.md, examples/ with two ADR examples and one RFC example
    - Commit and push the initial scaffold
    - _Requirements: 3.4, 3.6, 3.7_

  - [ ] 6.5 Validate showcase README structural completeness
    - **Property 2: Showcase README structural completeness**
    - Create `scripts/tests/check-showcase-readmes.sh` that fetches each of the four READMEs with `gh api` and fails when the purpose line, the CI badge placeholder, or the table of contents heading is missing
    - **Validates: Requirements 3.6**
    - _Requirements: 3.6_

- [ ] 7. Checkpoint - Verify showcase repositories
  - Ensure all four repositories exist, contain their LICENSE and scaffold, and the README check passes. Ask the user if questions arise.

- [ ] 8. Profile completion and pinning
  - [ ] 8.1 Add the missing sections to the Profile README
    - Add Stats and Activity sections that reference `stats-card.svg` and `activity-graph.svg`
    - Add a featured projects section that lists each pinned Showcase_Repo with a one-line description
    - Keep the README in English
    - _Requirements: 1.6, 1.7, 1.8, 1.9, 6.4_

  - [ ] 8.2 Create the profile automation workflow
    - Create `.github/workflows/update-profile.yml` in the Profile_Repo
    - Add a daily cron at 06:00 UTC and `workflow_dispatch`, with `permissions: contents: write`
    - Download both SVGs to `.new` files with `curl -sSf` and rename them only after both succeed
    - Commit only the two SVG files and only when `git diff --quiet` reports a change
    - Pin `actions/checkout` to the same commit SHA as the hub workflows
    - Commit the first copies of both SVG files by hand, then run the workflow once with `workflow_dispatch`
    - _Requirements: 6.1, 6.2, 6.3, 6.5_

  - [ ] 8.3 Create the pin guide script
    - Create `scripts/pin-repos.sh` in the hub
    - Read the current pins with the GraphQL query and print which repositories to add and remove: 4 to 6 pins, at least 3 Showcase_Repos, none archived
    - Explain that pinning is done in the profile UI
    - After the user pins, verify the result with the same query
    - _Requirements: 3.5_

- [ ] 9. Final checkpoint - Ensure all deliverables are complete
  - Ensure the checks pass, the scripts are valid, the hub pull requests are merged, and all requirements are met. Ask the user if questions arise.

## Notes

- Tasks marked with `*` are optional and can be skipped for a faster MVP
- Hub work happens in this workspace (`massimoselvi/.github`) on a branch, merged through a pull request
- The Profile_Repo clone is at `/Volumes/MM4TB/Repos/massimoselvi/massimoselvi`, and showcase repositories are cloned beside it
- Tasks 5 and 6 change live GitHub repositories. Run the dry run, show the output, and wait for the user's confirmation first
- Do not write private repository names in any file of the hub, because the hub is public
- Property checks enumerate every row or repository, because the input sets are small and fixed

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "2.1", "2.2", "3.1", "3.2"] },
    { "id": 1, "tasks": ["3.3", "3.4"] },
    { "id": 2, "tasks": ["4"] },
    { "id": 3, "tasks": ["5.1", "5.2", "6.1", "6.2", "6.3", "6.4"] },
    { "id": 4, "tasks": ["5.3", "6.5"] },
    { "id": 5, "tasks": ["7"] },
    { "id": 6, "tasks": ["8.1", "8.2", "8.3"] },
    { "id": 7, "tasks": ["9"] }
  ]
}
```
