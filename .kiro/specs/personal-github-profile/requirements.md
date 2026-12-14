# Requirements Document

## Introduction

This feature curates Massimo Selvi's personal GitHub presence as a senior cloud architect and engineering manager. It was rewritten on 2026-12-14 to match the current state of the account and of `massimoselvi/.github`.

Current state that shapes the scope:

- `massimoselvi/.github` is already the default-files hub. It contains the community health files, issue forms, pull request template, label catalog, label sync targets, `docs/`, and CI workflows. It is public and must stay public. This requirement set keeps it and no longer asks to strip it.
- The Profile_README exists with a headline, bio, stack badges, and links. It has no Stats_Card, Activity_Graph, or featured projects section.
- Five of the six Stale_Repos are archived. `lerna-monorepo-starter-kit` is still active and pinned.
- None of the four Showcase_Repos exist. The pinned repositories are forks and older projects.
- No public own repository has topic tags. Seven of the thirteen Metadata_Targets have no description.
- The Profile_Repo has no workflow.

## Glossary

- **Profile_README**: The `README.md` in the Profile_Repo that renders on the GitHub profile page
- **Profile_Repo**: The repository `massimoselvi/massimoselvi`
- **Showcase_Repo**: A new public repository that demonstrates one area of expertise and is pinned on the profile. The four are `aws-serverless-reference-architecture`, `ai-augmented-sdlc-playbook`, `laravel-to-serverless-migration`, and `adr-rfc-templates`
- **Community_Health_Repo**: The public repository `massimoselvi/.github`, which holds the default community health files of the personal account
- **Metadata_Target**: One of the 13 public, own, non-fork, non-archived repositories that get a description and topics: `.github`, `massimoselvi`, `massimoselvi.github.io`, `aws-lambda-golang-todo-app`, `serverless-todo-api-go`, `pnpm-monorepo-starter-kit`, `seatlock`, `django_official_tutorial`, `so-elegant`, `iView`, `iView-first`, `vue-playground`, and `TravisCI-test`
- **Stale_Repo**: A public own repository that is archived or must be archived: `zeit-hello-world`, `ImmutableModel`, `laravel-passport`, `laravel-passport-consumer`, `lerna-monorepo-starter-kit`, and `multi-auth-laravel`
- **Metadata_Script**: `scripts/update-repo-metadata.sh` in the Community_Health_Repo, with its data file `scripts/repo-metadata.tsv`
- **Archive_Script**: `scripts/archive-stale-repos.sh` in the Community_Health_Repo
- **Pin_Guide**: `scripts/pin-repos.sh` in the Community_Health_Repo, a script that prints pinning instructions
- **Profile_Workflow**: The GitHub Actions workflow `.github/workflows/update-profile.yml` in the Profile_Repo
- **Stats_Card**: A generated SVG image of GitHub contribution metrics
- **Activity_Graph**: A generated SVG image of recent contribution activity
- **gh_CLI**: The GitHub command-line tool `gh`

## Requirements

### Requirement 1: Profile README Structure

**User Story:** As a visitor to Massimo Selvi's GitHub profile, I want a clear, well-structured README so that I understand his expertise and current focus.

#### Acceptance Criteria

1. THE Profile_README SHALL contain a headline that reads "Cloud Architect · AWS Serverless · AI-Augmented SDLC"
2. THE Profile_README SHALL contain a bio of no more than 4 sentences that summarizes professional identity and experience
3. THE Profile_README SHALL contain stack badges for TypeScript, Node.js, PHP, Go, AWS CDK, and Docker
4. THE Profile_README SHALL contain a current role line that names f.technology and refers to AI-augmented SDLC
5. THE Profile_README SHALL contain links to LinkedIn and f.technology
6. THE Profile_README SHALL be written in English
7. THE Profile_README SHALL contain a Stats_Card image
8. THE Profile_README SHALL contain an Activity_Graph image
9. THE Profile_README SHALL contain a featured projects section that lists each pinned Showcase_Repo with a one-line description

### Requirement 2: Repo Metadata Curation

**User Story:** As a recruiter or collaborator browsing Massimo's repositories, I want each public repository to have a description and topic tags so that I can see what it does.

#### Acceptance Criteria

1. WHEN a Metadata_Target has no description, THE Metadata_Script SHALL set a concise description through the gh_CLI
2. WHEN a Metadata_Target has no topic tags, THE Metadata_Script SHALL add between 2 and 6 topic tags through the gh_CLI
3. WHEN a Metadata_Target already has a description, THE Metadata_Script SHALL leave that description unchanged
4. THE Metadata_Script SHALL cover all 13 Metadata_Targets
5. WHERE the dry-run option is set, THE Metadata_Script SHALL print the intended changes and make no change to any repository
6. IF an update fails for one Metadata_Target, THEN THE Metadata_Script SHALL log a warning that names the repository and continue with the remaining repositories

### Requirement 3: Showcase Repository Creation

**User Story:** As a senior architect, I want dedicated showcase repositories pinned on my profile so that visitors see curated examples of my core competencies.

#### Acceptance Criteria

1. THE Showcase_Repo `aws-serverless-reference-architecture` SHALL contain an architecture diagram, CDK infrastructure scaffolding, ADR documents, and event-driven design documentation
2. THE Showcase_Repo `ai-augmented-sdlc-playbook` SHALL contain documentation on prompt patterns, governance guidelines, and tool evaluation criteria
3. THE Showcase_Repo `laravel-to-serverless-migration` SHALL contain migration pattern documents, an IaC examples folder, and a before-and-after architecture diagram
4. THE Showcase_Repo `adr-rfc-templates` SHALL contain an ADR template, an RFC template, and at least two worked examples
5. WHEN all Showcase_Repos exist, THE GitHub profile SHALL pin between 4 and 6 repositories, including at least 3 Showcase_Repos and no archived repository
6. THE Showcase_Repo SHALL each contain a README with a one-line purpose statement directly after the title, a CI badge placeholder, and a table of contents
7. THE Showcase_Repo SHALL each contain an MIT LICENSE file

### Requirement 4: Stale Repository Archival

**User Story:** As a profile owner, I want stale public repositories archived so that my repository list shows active work only.

#### Acceptance Criteria

1. THE Archive_Script SHALL target exactly the six Stale_Repos
2. WHEN a Stale_Repo is not archived, THE Archive_Script SHALL archive it with `gh repo archive`
3. WHEN a Stale_Repo is already archived, THE Archive_Script SHALL skip it and report that it was skipped
4. WHERE the dry-run option is set, THE Archive_Script SHALL print the repositories it would archive and make no change
5. IF an archive operation fails, THEN THE Archive_Script SHALL write the error to stderr and continue with the remaining repositories
6. WHEN `lerna-monorepo-starter-kit` is archived, THE Community_Health_Repo SHALL no longer list it in `.github/label-sync-targets.yml`

### Requirement 5: Community Health Repo Alignment

**User Story:** As a profile owner, I want the Community_Health_Repo and its specification to agree so that the public hub stays consistent, public, and free of private names.

#### Acceptance Criteria

1. THE Community_Health_Repo SHALL retain `ACCESSIBILITY.md`, `CODE_OF_CONDUCT.md`, `CONTRIBUTING.md`, `SECURITY.md`, `SUPPORT.md`, the pull request template, the issue forms, the label catalog, and the label sync targets
2. THE Community_Health_Repo SHALL NOT contain `profile/README.md` or a `workflow-templates/` folder, because GitHub applies both to organization accounts only
3. THE Community_Health_Repo SHALL NOT name a private repository in any file
4. THE Community_Health_Repo SHALL document every top-level folder it contains in `docs/scope.md`, including `scripts/`
5. THE `docs/scope.md` file SHALL NOT describe a conflict with this specification once the specification matches the repository
6. WHEN a file is added or changed in the Community_Health_Repo, THE change SHALL reach `main` through a pull request

### Requirement 6: Profile Automation

**User Story:** As a profile owner, I want an optional workflow that keeps my stats and activity graph fresh so that visitors see current information.

#### Acceptance Criteria

1. WHERE profile automation is enabled, THE Profile_Repo SHALL contain the Profile_Workflow with a cron schedule and a manual trigger
2. WHERE profile automation is enabled, THE Profile_Workflow SHALL refresh the Stats_Card and the Activity_Graph at least once every 24 hours
3. WHERE profile automation is enabled, THE Profile_Workflow SHALL commit only when a generated file changed
4. WHERE profile automation is enabled, THE Profile_README SHALL reference the files that the Profile_Workflow commits
5. IF a fetch in the Profile_Workflow fails, THEN THE Profile_Workflow SHALL leave the existing committed files unchanged
