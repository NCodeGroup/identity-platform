# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.4.0] - 2026-12-31

### Added

- `agents`: `/audit-conventions`, in Claude Code, Copilot Chat and Copilot CLI, ranks where the code doesn't follow
  `AGENTS.md`, its instruction files and the decision records, without changing a file; `/address-feedback`, in
  Claude Code, answers every open comment on one pull request and pushes the fixes it judges sound.
- `ci`: The `template-update` workflow keeps one `template-update` issue open while a newer project-template version
  is out. `code-review-auto-merge` turns on auto-merge for a Dependabot pull request that only moves the NCode Review
  pin, by a merge method the repository and `main`'s ruleset allow (squash here).
- `ci`: `copilot-setup-steps` prepares the Copilot cloud agent's runner with OpenTofu and terraform-docs, installed as
  `validate` installs them.
- `docs`: `CONTRIBUTING.md`, and the project template's decision records in `docs/decisions/project-template/`, with
  the three this repository overrides (project-template ADR-0013, ADR-0007 and ADR-0010) listed in `AGENTS.md`.
- `docs`: The contribution policy is `curated`: issues and discussion are welcome, and code is by invitation while
  the design settles, as `CONTRIBUTING.md`, `README.md` and `AGENTS.md` say. `CODE_OF_CONDUCT.md`, `GOVERNANCE.md`,
  `ROADMAP.md` and the architecture, assurance-case, best-practices and standard-replies pages under `docs/` come
  with project-template v0.145.2 ([#37](https://github.com/NCodeGroup/identity-platform/issues/37)).
- `ci`: `codeql` runs CodeQL on every pull request in place of CodeQL's default setup, `scorecard` scores the
  repository with OpenSSF Scorecard, and `tag-release` comes with the template and does nothing while
  `release: none` ([#37](https://github.com/NCodeGroup/identity-platform/issues/37)).
- `agents`: `/run-issues-all-in`, `/best-practices`, `/decompose-issue` and `/offer-issues`, and
  `/address-feedback` and `/run-feedback` as Copilot prompts and skills too ([#37](https://github.com/NCodeGroup/identity-platform/issues/37)).
- `ci`: `ci`'s `Markdown checks` job fails on a relative link or heading anchor in a tracked Markdown file that points
  nowhere; `dependency-review` fails a pull request that adds a dependency with a known vulnerability of moderate
  severity or above; `merge-gate` checks the merge gate under `merge: auto` and does nothing under this repository's
  `merge: person`.
- `docs`: A dev container, `.devcontainer/`, opens the repository in a GitHub Codespace or VS Code's Dev Containers
  with Git, PowerShell 7 and the tools the local checks run: `build/Install-Tools.ps1` installs tenv with the
  OpenTofu version in `.opentofu-version`, terraform-docs, gitleaks and pre-commit, checks each download against the
  SHA-256 its release publishes, and runs `pre-commit install` unless `core.hooksPath` is set. Dependabot moves its
  image and Features. `SECURITY.md` says how to verify a release with `gh release verify`
  ([NCodeGroup/Identity#976](https://github.com/NCodeGroup/Identity/issues/976)).
- `agents`: `/run-epic #<number>`, in Claude Code, Copilot Chat and Copilot CLI, takes an epic in this repository
  from open to closed one pass at a time: each run works out each story's stage from GitHub, advances it by at most
  one action through `/run-issues-all-in`, `/run-feedback`, `/ship-plan` and `/finish-plan`, and edits one status
  comment on the epic; under `merge: person`, each story stops at the merge recommendation
  ([NCodeGroup/project-template#657](https://github.com/NCodeGroup/project-template/issues/657)).
- `agents`: `/plan-fable <request>` plans any kind of work on the Fable model, and `/replan-fable N` re-plans a step
  that still comes back after two Opus re-plans; a person starts each in Claude Code, each stops when the session
  isn't on Fable, and neither has a Copilot version (project-template
  [ADR-0908](docs/decisions/project-template/0908-a-person-starts-plan-fable-and-replan-fable-to-plan-on-fable.md)).
- `agents`: `.template/Get-PlanState.ps1 -ProtectedPathsList` prints the Markdown list of the protected paths a branch
  changes, and `/ship-plan` copies it into the pull request's `Protected paths changed:` line
  ([NCodeGroup/project-template#1182](https://github.com/NCodeGroup/project-template/issues/1182)).
- `agents`: A pull request whose plan names in its Goal, by its URL, each failed run it fixes is recommended, and under
  `merge: auto` landed, without re-running those runs (project-template
  [ADR-0912](docs/decisions/project-template/0912-a-pull-request-whose-plan-fixes-the-failed-runs-lands-while-the-line-is-stopped.md)).
- `agents`: An issue whose work waits on an event no GitHub issue tracks opens with a `Waits on` callout, and an issue
  whose own text makes its work wait on an event that hasn't happened isn't ready to plan; `/triage-issues`,
  `/plan-issue`, `/decompose-issue` and `/run-issues-all-in` read it (project-template
  [ADR-0914](docs/decisions/project-template/0914-an-issue-that-waits-on-an-event-no-issue-tracks-opens-with-a-waits-on-callout.md)).
- `agents`: `.template/check-default-branch.mjs` checks the default branch's newest commit for Stop the Line and
  prints `state=runs`, `state=waits` or `state=stopped` with a line for each failed run, unfinished run and push
  workflow that has no run on the commit; `/run-issues`, `/run-issues-all-in`, `/run-feedback` and `/run-epic`
  read it (project-template
  [ADR-0918](docs/decisions/project-template/0918-the-default-branch-check-prints-its-state-and-one-line-per-finding.md),
  [ADR-0919](docs/decisions/project-template/0919-a-default-branch-check-that-cant-run-stops-the-line.md)).
- `agents`: `.template/apply-plan-step.mjs` applies a step of `PLAN.md` to a folder as an executor reads it,
  `.template/read-skill.mjs` gives a skill split into parts as one text, and `.template/template-owned.txt` lists
  the files the template owns in the project.
- `agents`: The planning, executor, review and ship commands handle an outside plan, one whose files all lie in a
  repository other than this one, with a `Target:` line and a draft pull request to that repository (project-template
  [ADR-0920](docs/decisions/project-template/0920-an-outside-plan-commits-in-its-targets-clone-and-lands-through-a-draft-pull-request.md)).
- `ci`: `.github/workflows/code-review-pin.yml` comes with the update. Its `Code review pin` job loads the NCode Review release that `code-review.yml` pins, before a pull request that moves the pin merges, so a release whose action file doesn't load can't merge itself (project-template [ADR-0944](docs/decisions/project-template/0944-a-pin-update-of-ncode-review-loads-the-release-before-it-merges.md)). The merge gate requires the job once the project template's `tools/Set-RepositoryBaseline.ps1 -Repo NCodeGroup/identity-platform` runs for this repository after this update merges.
- `agents`: A plan can hold its pull request for a person's check with a `- Hold:` line under its Decisions; no run lands such a pull request under `merge: auto` (project-template [ADR-0943](docs/decisions/project-template/0943-a-plan-can-hold-its-pull-request-for-a-persons-check.md)).
- `agents`: `.github/copilot/settings.json` starts Copilot CLI on the Sonnet model without a `/model` step and adds
  no `Co-authored-by: Copilot` trailer (project-template
  [ADR-0947](docs/decisions/project-template/0947-coordinators-stay-thin-stages-run-in-fresh-contexts-and-code-does-the-mechanics-and-the-waiting.md),
  [ADR-0948](docs/decisions/project-template/0948-copilot-clis-co-author-trailer-stays-off-too.md)).
- `agents`: `.template/watch-pull-requests.mjs` waits on pull requests and on a commit's Actions runs with no model
  turns, so `/run-issues`, `/run-feedback`, `/run-epic` and `/ship-plan` spend a turn only when something happens.
- `agents`: A Claude Code command longer than one read is split into `.claude/commands/<command>.md` and
  `.claude/command-parts/<command>/` (project-template
  [ADR-0953](docs/decisions/project-template/0953-a-claude-code-command-longer-than-one-read-is-split-as-a-skill-is.md)).
- `aws-kms-roles-anywhere`: IAM Roles Anywhere access to one KMS key for a workload outside AWS: a trust anchor for the
  workload CA, a profile, and a role that can only encrypt and decrypt with the key and the `ncode-identity:root-context`
  encryption-context key; outputs the ARNs the `ncode-identity-host` chart takes
  ([NCodeGroup/Identity#177](https://github.com/NCodeGroup/Identity/issues/177)).
- `agents`: `.github/copilot/settings.json` sets `contextTier: long_context`, so a Copilot CLI session's instructions
  and tools fit its context budget (project-template
  [ADR-0972](docs/decisions/project-template/0972-a-repository-that-names-copilot-clis-model-names-its-context-tier-too.md)).
- `agents`: `.claude/rules/opentofu.md` has Claude Code read the OpenTofu conventions before it edits a `.tf` or
  `.tftest.hcl` file.
- `agents`: `.template/check-instructions.mjs`, which CI's `Markdown checks` job runs, fails when an instruction file
  passes 65,000 characters or the instruction files an agent loads pass 160,000 (project-template
  [ADR-0976](docs/decisions/project-template/0976-an-instruction-file-loads-with-the-files-its-rules-govern-within-a-size-limit.md)).
- `agents`: `.githooks/commit-msg` refuses a commit whose first line isn't Conventional Commits where
  `core.hooksPath` is `.githooks` (project-template
  [ADR-0978](docs/decisions/project-template/0978-commit-subjects-and-pull-request-titles-follow-conventional-commits.md)).
- `oci-oke`: An OCI OKE Basic cluster with the flannel overlay, its VCN and one node pool, for the lab: the API endpoint
  is private, and only the workers and a session of the OCI Bastion, which admits `api_client_cidrs`, reach it; the
  workers have no public address; and the public load balancer subnet admits only ports 80 and 443
  ([NCodeGroup/Identity#1333](https://github.com/NCodeGroup/Identity/issues/1333),
  [ADR-1521](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1521-the-hosted-platform-runs-production-on-akamai-lke-in-washington-dc-and-its-lab-on-oci-oke-basic-in-phoenix.md),
  [ADR-1559](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1559-the-pipeline-reaches-the-lab-clusters-api-through-an-oci-bastion-session.md)).
- `flux-bootstrap`: Installs the Flux Operator 0.65.0 and one FluxInstance that syncs a release tag of a Git
  repository, and writes the `flux-system/cluster-settings` ConfigMap the cluster's Kustomizations substitute from
  ([NCodeGroup/Identity#1333](https://github.com/NCodeGroup/Identity/issues/1333)).
- `aws-ssm-secrets`: A cell's, or a cluster's, Parameter Store prefix, its own KMS key, the reader role a cluster's
  External Secrets Operator assumes, which reads and decrypts only that prefix, and secrets OpenTofu generates and
  writes through write-only arguments, so they are in neither the plan nor the state
  ([NCodeGroup/Identity#927](https://github.com/NCodeGroup/Identity/issues/927),
  [ADR-1526](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1526-the-platforms-cluster-secrets-reach-each-cluster-from-aws-parameter-store-through-external-secrets-operator.md)).
- `aws-roles-anywhere-role`: An IAM Roles Anywhere trust anchor, role and profile for a workload outside AWS, with
  the policy the caller gives ([NCodeGroup/Identity#927](https://github.com/NCodeGroup/Identity/issues/927)).
- `external-secrets`: The in-cluster component `kubernetes/components/external-secrets`, External Secrets Operator
  3.0.0 pinned by digest, whose controller reaches AWS through IAM Roles Anywhere with AWS's credential helper as a
  native sidecar; `validate` builds every directory under `kubernetes/components/`
  ([NCodeGroup/Identity#927](https://github.com/NCodeGroup/Identity/issues/927)).
- `github-repository`: `code_scanning_tools` adds a code scanning rule to the `default-branch` ruleset that blocks a
  pull request adding an alert at each tool's thresholds; it adds none by default
  ([NCodeGroup/Identity#968](https://github.com/NCodeGroup/Identity/issues/968)).
- `github-repository`: `merge_queue` adds a squash merge queue to the `default-branch` ruleset,
  `require_last_push_approval` requires the last push to a pull request to be approved by someone else,
  `required_status_check_integrations` pins a required check to the app that must report it, such as GitHub Actions,
  and `strict_required_status_checks = false` lets a pull request merge without being up to date with the default
  branch; by default each leaves the ruleset as it is
  ([NCodeGroup/Identity#968](https://github.com/NCodeGroup/Identity/issues/968)).
- `cloudflare-zone`: `redirect_url` redirects the apex and `www.` with a 301 to another origin, keeping the path and
  query string; such a zone turns Universal SSL on and lists Cloudflare's CAs in its CAA records
  ([NCodeGroup/Identity#750](https://github.com/NCodeGroup/Identity/issues/750)).
- `ci`: The `Configuration scan` check, a job of `validate`, scans the OpenTofu and Kubernetes configuration with
  Trivy, pinned in `.trivy-version` and checked against its release's SHA-256, and fails on every finding that no
  `#trivy:ignore` comment suppresses with its reason; the dev container and the Copilot cloud agent install the same
  Trivy ([NCodeGroup/Identity#969](https://github.com/NCodeGroup/Identity/issues/969)).
- `ci`: The weekly `tool-pins` workflow reports, in its summary and as warnings, each pin of OpenTofu, terraform-docs,
  Trivy, tenv, uv and pre-commit that is behind an upstream release at least seven days old, and never fails on one
  ([NCodeGroup/Identity#985](https://github.com/NCodeGroup/Identity/issues/985)).
- `ci`: The `mirror-images` workflow copies each third-party image that `.github/mirror-images.json` lists, with its
  publisher's digest, to `ghcr.io/ncodegroup/mirror/<registry>/<repository>` and signs the copy keyless from `main`,
  after it verifies the publisher's keyless signature where the list names its signer and scans the linux/amd64 and
  linux/arm64 images with Grype, failing on a fixed vulnerability of high severity or above that the list doesn't
  accept with a reason; a pull request that changes the list runs the same checks, Renovate proposes each new tag and
  digest, and `validate` fails while a Kubernetes component names an image the list doesn't hold
  ([#104](https://github.com/NCodeGroup/identity-platform/issues/104),
  [ADR-1569](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1569-each-cluster-admits-only-signed-images-from-the-platforms-registry.md)).
- `flux-bootstrap`: `image_mirror` pulls the Flux Operator's image and Flux's from a mirror that keeps each image as
  `<image_mirror>/<registry>/<repository>`, such as `ghcr.io/ncodegroup/mirror`; Flux's distribution is named as the
  `upstream-alpine` variant, whose images the operator pins by digest and which it already picks for `ghcr.io/fluxcd`,
  so a caller without a mirror installs the same images
  ([#104](https://github.com/NCodeGroup/identity-platform/issues/104)).

### Changed

- `ci`: `validate`, the Copilot setup steps and the dev container install the terraform-docs version
  `.terraform-docs-version` names, and `validate` runs the tests of `build/Install-Tools.ps1`;
  the `devcontainer` workflow builds the dev container on each pull request that changes it and runs the tools and the
  pre-commit hooks in it ([NCodeGroup/Identity#976](https://github.com/NCodeGroup/Identity/issues/976)).
- `ci`: The project template moves from v0.49.0 to v0.61.2. `code-review-auto-merge` picks the merge method from the
  repository's settings and `main`'s ruleset, so it no longer fails here for lack of a merge commit
  ([NCodeGroup/project-template#195](https://github.com/NCodeGroup/project-template/issues/195)). `/run-feedback` and the updated `/run-issues` and `/address-feedback` commands, and project-template ADRs 0012 to 0014, come with
  it.
- `ci`: A warning from `tofu init`, `validate` or `test` fails the `validate` check like an error
  (`build/tofu-strict.ps1`, tested by `build/tests/tofu-strict.tests.ps1`, PowerShell 7 scripts that run alike on Linux,
  macOS and Windows) ([NCodeGroup/Identity#977](https://github.com/NCodeGroup/Identity/issues/977)). OpenTofu exits 0 on
  a warning, so warnings passed before.
- `ci`: `validate` and the Copilot setup steps download terraform-docs with `gh release download` and the job's token,
  which signs a fresh asset URL for each download, and still check its SHA-256.
- `bootstrap`: Consumes the components at v0.3.1 and turns on the repository's auto-merge (`allow_auto_merge = true`),
  so a pull request can be set to merge on its own once everything the default branch ruleset requires has passed.
- `agents`: The plan-and-execute workflow follows project-template v0.61.2. The Landing section adds `review-bots`,
  `max-review-rounds` and `prelude`, and `Get-PlanState.ps1` makes its network calls at the same time.
- `ci`: `ci` checks the decision index, cancels a run that a newer push supersedes (never a `main` commit's), and
  stops after 30 minutes. Dependabot gives the NCode Review action, and each ecosystem's security updates, pull
  requests of their own.
- `agents`: `/ship-plan` files a plan's follow-ups as issues in NCodeGroup/Identity (`follow-ups: NCodeGroup/Identity`),
  where the platform's pending work is tracked, instead of listing them.
- `agents`: The project template moves from v0.61.2 to v0.145.2, with its commands, agents and decision records up
  to ADR-0058 ([#37](https://github.com/NCodeGroup/identity-platform/issues/37)).
- `ci`: `code-review` pins NCode Review v1.7.0, approves a clean pull request through the NCode Review Approver,
  and reviews Dependabot's pull requests and, once ready, a fork's ([#37](https://github.com/NCodeGroup/identity-platform/issues/37)).
- `agents`: `.claude/settings.json` takes the template's permissions: Claude Code runs `Bash` and `PowerShell`
  commands, `git push` included, without a prompt, so the plan workflow runs unattended; its deny rules keep only the Read tool off
  `.env` files and `secrets/` ([#37](https://github.com/NCodeGroup/identity-platform/issues/37)).
- `docs`: `GOVERNANCE.md` names @polewskm as the maintainer and the organization's owner, `ROADMAP.md` sets the
  platform's direction from its decision records and open issues and lists what they rule out, and
  `docs/assurance-case.md` states the security requirements, the threat model and its trust boundary, the design
  principles, the weaknesses countered and the evidence for each
  ([NCodeGroup/Identity#963](https://github.com/NCodeGroup/Identity/issues/963)).
- `agents`: The project template moves from v0.145.2 to v0.153.0, with its commands and decision records up to
  ADR-0067. The Landing section names `merge: person`, so a person still merges every pull request.
- `ci`: `codeql` analyzes JavaScript only when a tracked script lies outside a dot-folder, so the template's
  `.template/check-markdown.mjs` alone adds no analysis that fails
  ([NCodeGroup/project-template#671](https://github.com/NCodeGroup/project-template/issues/671)).
- `ci`: `code-review`'s comments drop the project-template ADR-0009 cooldown exception for the NCode Review v1.7.0
  pin, which reaches ADR-0009's three days on 2026-11-30T21:24Z
  ([NCodeGroup/Identity#962](https://github.com/NCodeGroup/Identity/issues/962)).
- `agents`: The project template moves from v0.153.0 to v0.154.1, with project-template ADR-0068: a repository's
  `.copier-answers.yml`, `AGENTS.md` Landing section and default-branch workflows are its manifest, from which the
  template's `tools/Set-RepositoryBaseline.ps1 -Repo NCodeGroup/identity-platform` derives the required checks, and
  `.template/Update-Project.ps1` prints that command after each update. `ci`'s `Markdown checks` job leaves out
  Markdown files under a `vendor/` folder, and the template's files wrap their comment lines at 120 columns
  ([#50](https://github.com/NCodeGroup/identity-platform/issues/50)).
- `agents`: The project template moves from v0.154.1 to v0.154.5. Template updates keep Copier's clone of the
  template in a folder of their own run, so updates running at once on one PC no longer fail; the trial run of
  `/plan-template-update` prints the baseline command the update prints; `/run-feedback` and `/run-issues` recommend
  the merge of a pull request whose first review has no finding; and `.template/Get-PlanState.ps1` reads a pull
  request that was brought up to date and then merged as landed. `codeql`'s dot-folder filter takes the template's
  wording ([NCodeGroup/project-template#687](https://github.com/NCodeGroup/project-template/issues/687),
  [#686](https://github.com/NCodeGroup/project-template/issues/686),
  [#688](https://github.com/NCodeGroup/project-template/issues/688),
  [#694](https://github.com/NCodeGroup/project-template/issues/694)).
- `agents`: The project template moves from v0.154.5 to v0.156.0. `/run-issues`, `/run-issues-all-in` and
  `/run-feedback` open their merge recommendation with `Autopilot: ready to merge at <head commit>.`, so a later run
  knows whether a pull request's head was already recommended; `/plan-template-update` judges the open follow-up
  issues against the update, and the follow-up check of `/ship-plan` and `/run-feedback` looks at every open
  follow-up when a branch changes the template version, so the update's pull request closes the follow-ups it
  completes ([NCodeGroup/project-template#657](https://github.com/NCodeGroup/project-template/issues/657),
  [#698](https://github.com/NCodeGroup/project-template/issues/698)).
- `agents`: The project template moves from v0.156.0 to v0.158.0. Stop the Line, in `/run-issues`, `/run-issues-all-in`,
  `/run-feedback` and `/run-epic`, leaves Dependabot's update jobs out of the runs on the default branch's newest
  commit, so a failed one no longer holds back a merge recommendation (project-template ADR-0069);
  `/plan-template-update` takes the hunk an open follow-up asks for in a project-owned file that an earlier update
  deferred; `/run-epic` also runs an epic in another repository, such as NCodeGroup/Identity, across the repositories
  its Repositories callout names, and holds a story until its blocker's release is published (ADR-0070 and ADR-0072);
  and `tag-release` and the Landing section in `AGENTS.md` name the template's new `publish-image` workflow, which
  publishes a project's container images, while this repository builds none (ADR-0071)
  ([NCodeGroup/project-template#702](https://github.com/NCodeGroup/project-template/issues/702),
  [#701](https://github.com/NCodeGroup/project-template/issues/701),
  [#658](https://github.com/NCodeGroup/project-template/issues/658),
  [#705](https://github.com/NCodeGroup/project-template/issues/705),
  [#706](https://github.com/NCodeGroup/project-template/issues/706)).
- `agents`: The project template moves from v0.158.0 to v0.162.0. A dependent issue that `/decompose-issue`,
  `/plan-issue`, `/ship-plan` or `/plan-template-update` files starts once its blocker's release is published and
  takes that release in a step of its own (project-template ADR-0070); Stop the Line treats a `push` workflow that
  never ran on a merge commit within two hours as a failed run (ADR-0080); ADR-0078 and ADR-0079 record how
  `/run-epic` works; `code-review-auto-merge` turns on auto-merge for an NCode Review pin bump only where `main`'s
  rules require a status check; `tag-release` reads the repository's visibility through the REST API, and gets the
  template's hourly run, which finds a release whose push event was dropped, only where `AGENTS.md` tags releases, so
  not here; and the template's container image and Helm chart records, ADR-0073 to ADR-0076, arrive while this
  repository builds neither. `codeql`'s comment names `tag-release`'s policy job as the fourth copy of its visibility
  step
  ([NCodeGroup/project-template#739](https://github.com/NCodeGroup/project-template/issues/739),
  [#737](https://github.com/NCodeGroup/project-template/issues/737),
  [#732](https://github.com/NCodeGroup/project-template/issues/732),
  [#734](https://github.com/NCodeGroup/project-template/issues/734),
  [#710](https://github.com/NCodeGroup/project-template/issues/710),
  [#731](https://github.com/NCodeGroup/project-template/issues/731)).
- `agents`: The project template moves from v0.162.0 to v0.165.0. Each plan writes its changelog entries to a file of
  its own in `changelog.d/`, and a release folds them into `CHANGELOG.md` with `./.template/Publish-Release.ps1 -Fold`
  after it tags `main`, so plans that run at the same time don't conflict on the changelog; the README's Releasing
  section, `CONTRIBUTING.md` and `GOVERNANCE.md` say so (project-template
  [ADR-0081](docs/decisions/project-template/0081-changelog-entries-are-a-file-per-plan-and-the-merge-settles-the-version.md)).
  `/ship-plan` renumbers a template decision record another plan took first; `codeql` skips its jobs in a merge
  queue, where the `push` run analyzes the same merge commit
  ([ADR-0084](docs/decisions/project-template/0084-a-merge-queues-codeql-run-analyzes-nothing.md)); `tag-release`
  fails, naming the exit code, when it can't find the commit to tag; and `AGENTS.md`'s Landing section counts a
  `push` workflow with no run on a merge commit two hours after it landed as a failed run (ADR-0080). The template's
  image, chart and Scorecard records, ADR-0082, ADR-0083, ADR-0085 and ADR-0086, arrive while this repository builds
  neither an image nor a chart
  ([NCodeGroup/project-template#744](https://github.com/NCodeGroup/project-template/issues/744),
  [#764](https://github.com/NCodeGroup/project-template/issues/764),
  [#761](https://github.com/NCodeGroup/project-template/issues/761),
  [#746](https://github.com/NCodeGroup/project-template/issues/746)).
- `agents`: The project template moves from v0.165.0 to v0.166.0. A release made by hand publishes the notes
  `./.template/Publish-Release.ps1 -Notes` writes, and `-Fold` also moves each `changelog.d/` entry file no release
  published into `CHANGELOG.md`'s `## [Unreleased]`, so the changelog stays current between releases; the README's
  Releasing section, `AGENTS.md`, `CONTRIBUTING.md` and `GOVERNANCE.md` say so (project-template
  [ADR-0087](docs/decisions/project-template/0087-notes-come-from-publish-release-and-release-none-folds-every-entry-file.md)).
  The comments above the visibility step in `scorecard`, `dependency-review` and `tag-release` name the template's
  `codeql.yml`
  ([NCodeGroup/project-template#771](https://github.com/NCodeGroup/project-template/issues/771),
  [#772](https://github.com/NCodeGroup/project-template/issues/772),
  [#773](https://github.com/NCodeGroup/project-template/issues/773),
  [#774](https://github.com/NCodeGroup/project-template/issues/774)).
- `agents`: The project template moves from v0.166.0 to v0.167.1. `/run-epic` asks once, before its first action,
  whether to run one pass or run on autopilot, passes back to back until the epic closes or every story left waits
  on a person, and `mode:pass` or `mode:autopilot` in the request answers it up front; a pull request that a renumber
  or merge step merged `main` into lands by a squash here, never by rebasing (project-template
  [ADR-0088](docs/decisions/project-template/0088-the-epic-runner-asks-once-whether-to-run-one-pass-or-run-on-autopilot.md),
  [ADR-0089](docs/decisions/project-template/0089-a-pull-request-holding-a-merge-of-the-default-branch-never-lands-by-rebasing.md);
  [NCodeGroup/project-template#776](https://github.com/NCodeGroup/project-template/issues/776),
  [#778](https://github.com/NCodeGroup/project-template/issues/778)).
- `agents`: The project template moves from v0.167.1 to v0.173.0. The planning commands read an epic's
  `Autopilot: epic status` comment before they plan one of its stories and stop on a story a `/run-epic` run holds;
  Claude Code's auto memory is off, and a lesson no change in hand can hold goes into an issue in the library
  repository; reports hand work over as one command or decision; `/run-epic` files an epic's lessons in the
  repositories they change and links a story in another repository as `<owner/repo>#<number>`; and
  `.template/Test-MergeGate.ps1 -Landing -PullRequest <number>` counts the NCode Review Approver's approval of the
  head where its secret can't be read (project-template
  [ADR-0090](docs/decisions/project-template/0090-claude-codes-auto-memory-is-off-and-a-lesson-no-change-holds-is-an-issue.md),
  [ADR-0091](docs/decisions/project-template/0091-the-landing-check-counts-the-approvers-approval-of-the-head-where-its-secret-cant-be-read.md);
  [NCodeGroup/project-template#781](https://github.com/NCodeGroup/project-template/issues/781),
  [#785](https://github.com/NCodeGroup/project-template/issues/785),
  [#801](https://github.com/NCodeGroup/project-template/issues/801),
  [#806](https://github.com/NCodeGroup/project-template/issues/806)).
- `docs`: `README.md` and `CONTRIBUTING.md` name PowerShell 7.6 or later, which the workflow commands' reads of
  GitHub bodies and the project template's scripts need
  ([NCodeGroup/project-template#780](https://github.com/NCodeGroup/project-template/issues/780),
  [#797](https://github.com/NCodeGroup/project-template/issues/797)).
- `agents`: The project template moves from v0.173.0 to v0.175.0. Every command and prompt it ships, except
  `execute-step`, and the planner, reviewer and orchestrator agents end by filing the problems their run met with a
  shipped command, script or file as `feedback` issues in the repository the Landing section's new
  `template-feedback` line names, `NCodeGroup/project-template` here, and the lessons about this repository where
  `follow-ups` sends them; a plan's follow-up whose files are in another repository starts with
  `` `<owner/repo>`: `` and `/ship-plan` files it there; a template update records each template version it takes
  as a `- Template <tag>:` decision that `/ship-plan` lists in the pull request description; and `/run-epic` skips
  a Ready story that already has a `Plan snapshot.` comment (project-template
  [ADR-0092](docs/decisions/project-template/0092-every-command-files-the-problems-and-lessons-of-its-run-as-issues.md),
  [ADR-0093](docs/decisions/project-template/0093-a-follow-up-is-filed-in-the-repository-whose-files-it-changes.md);
  [NCodeGroup/project-template#812](https://github.com/NCodeGroup/project-template/issues/812),
  [#813](https://github.com/NCodeGroup/project-template/issues/813),
  [#816](https://github.com/NCodeGroup/project-template/issues/816)).
- `agents`: A pull request opens as a draft: the Landing section's `draft` line is `yes`, so marking a pull request
  ready is the maintainer's review, as the project template's update asks once the NCode Review Approver is set up
  (project-template
  [ADR-0036](docs/decisions/project-template/0036-a-required-approval-is-met-by-ncode-reviews-approver-app.md)).
- `agents`: The project template moves from v0.175.0 to v0.181.0. A template update's plan writes its changelog
  entries right before its gate, which stays the last step, and a step that changes no file, such as a check step or
  the gate, has the Files line `- Files: none`, for which `/orchestrate-plan` makes no commit; every `gh api` path
  that holds `{owner}` and `{repo}` is quoted for PowerShell; `/run-issues`, `/run-issues-all-in` and `/run-feedback`
  recommend no merge until every check run on the pull request's head has completed and none failed; `/triage-issues`
  judges an issue whose change already landed `done`; a `/run-issues-all-in` filter run takes the maintainer's word in
  the session as authorizing protected paths; and `/plan-feature`, `/plan-issue` and `/decompose-issue` name the web
  frontend stack, TypeScript, React and MUI built with Vite, and Astro Starlight for a documentation site
  (project-template
  [ADR-0094](docs/decisions/project-template/0094-a-maintainers-word-in-the-session-authorizes-protected-paths-in-a-filter-run.md),
  [ADR-0095](docs/decisions/project-template/0095-a-web-frontend-uses-typescript-react-and-mui-and-a-documentation-site-uses-starlight.md);
  [NCodeGroup/project-template#821](https://github.com/NCodeGroup/project-template/issues/821),
  [#822](https://github.com/NCodeGroup/project-template/issues/822),
  [#834](https://github.com/NCodeGroup/project-template/issues/834),
  [#840](https://github.com/NCodeGroup/project-template/issues/840),
  [#846](https://github.com/NCodeGroup/project-template/issues/846),
  [#847](https://github.com/NCodeGroup/project-template/issues/847),
  [#862](https://github.com/NCodeGroup/project-template/issues/862)).
- `docs`: `CONTRIBUTING.md` and `README.md` name PowerShell 7.6 or later wherever they name PowerShell
  ([NCodeGroup/project-template#818](https://github.com/NCodeGroup/project-template/issues/818)).
- `agents`: The project template moves from v0.181.0 to v0.191.0. Planning and re-planning run on Opus and every other
  stage on Sonnet: the Copilot Orchestrator and `/orchestrate-plan` run on Sonnet and hand each re-plan to an Opus
  subagent, and the new `planning-stage` and `workflow-stage` agents and the Copilot Runner run a stage a coordinating
  command hands over; `/run-issues` runs two entries at once, or up to five with `parallel:<n>`, and it,
  `/run-issues-all-in`, `/run-feedback` and `/ship-plan` watch their pull requests and fix a conflict, a failing check,
  review feedback or a code scanning alert that holds one back; `/run-issues-all-in` stops before `/ship-plan` on a
  protected path its own plan changes; the state script prints `rerender` and `releasing`; a follow-up only a person can
  do is filed with the `needs-person` label; and a plan names its changelog entry file with the day it is written
  (project-template
  [ADR-0096](docs/decisions/project-template/0096-a-regenerated-copy-counts-as-its-source-and-a-filter-run-stops-on-its-own-protected-paths.md),
  [ADR-0097](docs/decisions/project-template/0097-planning-runs-on-opus-and-every-other-stage-on-sonnet.md),
  [ADR-0098](docs/decisions/project-template/0098-runs-watch-their-pull-requests-fix-what-blocks-them-and-run-independent-work-side-by-side.md),
  [ADR-0099](docs/decisions/project-template/0099-epic-workers-reach-their-storys-repositories-and-person-only-work-stays-off-the-epic.md);
  [NCodeGroup/project-template#833](https://github.com/NCodeGroup/project-template/issues/833),
  [#851](https://github.com/NCodeGroup/project-template/issues/851),
  [#916](https://github.com/NCodeGroup/project-template/issues/916),
  [#925](https://github.com/NCodeGroup/project-template/issues/925),
  [#926](https://github.com/NCodeGroup/project-template/issues/926),
  [#927](https://github.com/NCodeGroup/project-template/issues/927),
  [#930](https://github.com/NCodeGroup/project-template/issues/930)).
- `docs`: `AGENTS.md` says that a plan writes its changelog entries to a file of its own in `changelog.d/`, which model
  each stage runs on and how to switch to Sonnet in Copilot CLI, that `/run-issues` runs entries side by side and
  `/run-feedback` checks about every minute while a check run or a review is pending, and `CONTRIBUTING.md` names the
  PowerShell 7.6 floor once
  ([NCodeGroup/project-template#907](https://github.com/NCodeGroup/project-template/issues/907),
  [#914](https://github.com/NCodeGroup/project-template/issues/914),
  [#925](https://github.com/NCodeGroup/project-template/issues/925),
  [#926](https://github.com/NCodeGroup/project-template/issues/926)).
- `agents`: The project template moves from v0.191.0 to v0.203.0. A plan records an open issue it completes that isn't
  a follow-up in a `Completes #<number>` decision, and lists work only a CI run can do under its
  `## After the first CI run` section; `/run-issues` and `/run-feedback` re-run each failed check once before judging
  it, ask NCode Review for a review after declining or answering a `blocker` or `should-fix` finding, and post a
  round's `/review` request after its replies; a step still open when a plan's pull request merges becomes a follow-up
  that `/ship-plan` files; a `protected:yes` word authorizes protected paths from the start of a `/run-issues-all-in`
  or `/run-epic` run; `/ship-plan` names each re-planned step on a `Re-planned steps:` line of the pull request
  description; `.template/Test-MergeGate.ps1` counts a merge queue that merges one pull request at a time in place of
  the up-to-date requirement; and `.template/find-merge-hotspots.mjs` lists the files that merges change and conflict
  in most (project-template
  [ADR-0900](docs/decisions/project-template/0900-the-templates-every-project-records-continue-from-0900.md),
  [ADR-0901](docs/decisions/project-template/0901-a-protected-yes-word-in-the-request-authorizes-protected-paths-from-the-start.md),
  [ADR-0902](docs/decisions/project-template/0902-the-shipped-commands-improve-through-measured-changes-to-their-text.md),
  [ADR-0903](docs/decisions/project-template/0903-a-repositorys-answers-record-every-setting-the-baseline-takes-for-it.md),
  [ADR-0904](docs/decisions/project-template/0904-a-public-repository-merges-through-a-merge-queue-and-a-high-churn-file-takes-the-paved-path.md);
  [NCodeGroup/project-template#995](https://github.com/NCodeGroup/project-template/issues/995),
  [#1013](https://github.com/NCodeGroup/project-template/issues/1013),
  [#1015](https://github.com/NCodeGroup/project-template/issues/1015),
  [#1017](https://github.com/NCodeGroup/project-template/issues/1017),
  [#1019](https://github.com/NCodeGroup/project-template/issues/1019),
  [#1051](https://github.com/NCodeGroup/project-template/issues/1051),
  [#1056](https://github.com/NCodeGroup/project-template/issues/1056),
  [#1081](https://github.com/NCodeGroup/project-template/issues/1081)).
- `agents`: The project template moves from v0.203.0 to v0.205.0. A Copilot session whose subagent tool can't start
  the repository's custom agents runs each stage of the coordinating commands on a general-purpose subagent;
  `/ship-plan` waits for a release workflow run still going on the merge commit before it tags or publishes;
  `/address-feedback` answers a review bot's finding that only asks a question with `Autopilot: not changed` and
  gives an item an earlier commit fixed the verdict `fix`; the planning commands bring a plan branch up to the
  default branch before they read code and before they write `PLAN.md`; `/plan-issue` checks whether an issue's
  work has already landed; `/run-issues` and `/ship-plan` merge in a head someone else pushed that adds nothing
  their branch lacks; `.template/check-markdown.mjs` skips a fenced block indented under a list item; and
  `.template/Test-MergeGate.ps1` reads a `required_checks` name with its comma written twice (project-template
  [NCodeGroup/project-template#1110](https://github.com/NCodeGroup/project-template/issues/1110),
  [#1077](https://github.com/NCodeGroup/project-template/issues/1077),
  [#1143](https://github.com/NCodeGroup/project-template/issues/1143),
  [#1114](https://github.com/NCodeGroup/project-template/issues/1114),
  [#1125](https://github.com/NCodeGroup/project-template/issues/1125),
  [#1091](https://github.com/NCodeGroup/project-template/issues/1091),
  [#1090](https://github.com/NCodeGroup/project-template/issues/1090),
  [#1105](https://github.com/NCodeGroup/project-template/issues/1105),
  [#1136](https://github.com/NCodeGroup/project-template/issues/1136)).
- `agents`: The project template moves from v0.205.0 to v0.208.0. Each Copilot skill longer than one read is split
  into a `SKILL.md` and parts in its own `references/` folder, which a session reads when the part's case applies,
  and `build/agent-customizations.ps1` puts each part back where its text stood before it compares a skill with its
  prompt; `.template/Get-PlanState.ps1` prints `protected-paths`, and `/ship-plan` and `/run-issues-all-in` build the
  pull request's `Protected paths changed:` list from it; `/ship-plan` takes the extra instruction `answered`, which
  `/run-issues`, `/run-issues-all-in`, `/run-feedback` and `/run-epic` give it; `/replan-step` reads `PLAN.md` itself
  and, with `/review-plan-diff`, tries a step that gives code in a clone before it hands the step off;
  `/review-plan-diff` runs the generator and the suites one at a time and every command the plan's Review checklist
  names; `/run-issues` and `/address-feedback` judge a finding about a command by running it on a fixture;
  `/plan-issue` acts only on the comments of the run's own login or an owner, member or collaborator;
  `/decompose-issue` gives a story filed in its private epic's repository a `Part of` line and files only the stories
  ahead of one in a repository the epic hasn't created yet; `/analyze-decision` updates the records a new one
  supersedes; `/triage-issues` fetches `origin` before it judges an issue done; `/replan-step` writes a fix step a
  coordinator queued as no re-plan; the planning commands check that each read a step's new text makes says what its
  failure does; and `/run-epic` counts a blocker's release whose publication failed on its tagged commit as published
  once a later release that holds that commit is published (project-template
  [ADR-0906](docs/decisions/project-template/0906-a-shipped-skill-longer-than-one-read-is-split-into-parts-in-its-own-folder.md),
  [ADR-0907](docs/decisions/project-template/0907-a-split-skills-files-keep-within-a-read-limit-and-a-split-proves-its-text-unchanged.md),
  [NCodeGroup/project-template#1192](https://github.com/NCodeGroup/project-template/issues/1192),
  [#1193](https://github.com/NCodeGroup/project-template/issues/1193),
  [#1194](https://github.com/NCodeGroup/project-template/issues/1194),
  [#1195](https://github.com/NCodeGroup/project-template/issues/1195),
  [#1196](https://github.com/NCodeGroup/project-template/issues/1196),
  [#1197](https://github.com/NCodeGroup/project-template/issues/1197),
  [#1198](https://github.com/NCodeGroup/project-template/issues/1198),
  [#1199](https://github.com/NCodeGroup/project-template/issues/1199),
  [#1200](https://github.com/NCodeGroup/project-template/issues/1200),
  [#1158](https://github.com/NCodeGroup/project-template/issues/1158),
  [#1159](https://github.com/NCodeGroup/project-template/issues/1159),
  [#1156](https://github.com/NCodeGroup/project-template/issues/1156),
  [#1168](https://github.com/NCodeGroup/project-template/issues/1168),
  [#1154](https://github.com/NCodeGroup/project-template/issues/1154),
  [#1160](https://github.com/NCodeGroup/project-template/issues/1160),
  [#1153](https://github.com/NCodeGroup/project-template/issues/1153),
  [#1146](https://github.com/NCodeGroup/project-template/issues/1146),
  [#1145](https://github.com/NCodeGroup/project-template/issues/1145),
  [#1152](https://github.com/NCodeGroup/project-template/issues/1152),
  [#1147](https://github.com/NCodeGroup/project-template/issues/1147),
  [#1155](https://github.com/NCodeGroup/project-template/issues/1155),
  [#1149](https://github.com/NCodeGroup/project-template/issues/1149),
  [#1167](https://github.com/NCodeGroup/project-template/issues/1167)).
- `agents`: The project template moves from v0.208.0 to v0.212.0. `/plan-fable` and `/replan-fable` work from a session
  on any model (project-template
  [ADR-0909](docs/decisions/project-template/0909-a-session-on-any-model-starts-plan-fable-which-hands-the-planning-to-a-subagent-on-fable.md));
  `/run-issues` runs a fix step `/review-plan-diff` wrote as written, and `/run-issues` and `/address-feedback` check a
  review finding's claim only with a command the repository defines; `/ship-plan` files a plan's follow-ups only once
  the plan has landed, and judges them again after the merge; the plan format, `/plan-issue` and the other planning,
  executor, review, ship, run, address-feedback, triage and epic commands change as the template's release notes list
  for v0.209.0 to v0.212.0, and more of them are split into parts in a `references/` folder; the template's JavaScript
  modules carry its copyright and licence lines (project-template
  [ADR-0910](docs/decisions/project-template/0910-the-templates-javascript-modules-carry-the-templates-copyright-and-license.md)),
  and a project's property tests use the FsCheck package for its xUnit version (project-template
  [ADR-0911](docs/decisions/project-template/0911-property-tests-use-the-fscheck-package-for-the-projects-xunit-version.md)).
- `ci`: `validate` also runs in a merge queue, on `merge_group`, so the required check reports there and a queued
  pull request doesn't wait for it. A run for a merge queue entry or a `main` commit is never cancelled, as in
  `ci` ([#79](https://github.com/NCodeGroup/identity-platform/issues/79)).
- `agents`: The project template moves from v0.212.0 to v0.213.1. The plan format, `/replan-step`,
  `/review-plan-diff`, `/plan-issue`, `/ship-plan`, `/run-issues`, `/run-feedback`, `/run-epic`, `/address-feedback`
  and `/triage-issues` change as the template's release notes list for v0.213.0; `/run-feedback` resolves a landing
  pull request's threads and turns auto-merge off and on once for one the merge queue never took; and the template's
  decision records ADR-0913 to ADR-0919 come with the update.
- `ci`: `code-review` checks out the default branch with its tags, so a review can read a release's tree.
- `agents`: The project template moves from v0.213.1 to v0.227.0. The plan format, `/replan-step`, `/plan-fable`,
  `/run-issues`, `/run-feedback`, `/address-feedback`, `/run-epic`, `/triage-issues`, `/finish-plan` and the plan
  executor change as the template's release notes list, and the template's decision records ADR-0920 to ADR-0924
  come with the update.
- `agents`: `.template/check-markdown.mjs` fails a list item that only links a decision record, and
  `.template/Get-PlanState.ps1` prints its computed line as `in-pre-release:`, no longer `pre-release:`; this
  repository's Markdown and scripts need no change for either (project-template
  [ADR-0923](docs/decisions/project-template/0923-the-state-script-names-its-computed-pre-release-line-in-pre-release.md)).
- `ci`: The dev container's Dockerfile says its Ubuntu release comes from the `noble` tag (project-template
  [ADR-0924](docs/decisions/project-template/0924-a-dev-containers-base-names-its-own-ubuntu-release-never-the-runners.md)).
- `agents`: The project template moves from v0.227.0 to v0.234.0. A pull request's description names each issue
  its plan leaves open under `Issues this plan leaves open:`; `/plan-issue`'s and `/plan-bugfix`'s Copilot skills
  read their steps from more parts; the plan format, `/replan-step`, `/review-plan-diff`, `/ship-plan`,
  `/run-issues`, `/run-feedback`, `/address-feedback`, `/continue-plan`, `/run-epic` and `/triage-issues` change
  as the template's release notes list; and the template's decision records ADR-0925 and ADR-0926 come with the
  update (project-template
  [ADR-0925](docs/decisions/project-template/0925-an-outside-plans-target-is-the-repository-that-holds-the-storys-files.md),
  [ADR-0926](docs/decisions/project-template/0926-the-baseline-turns-off-approval-settings-that-block-every-merge-in-a-ruleset-of-the-owners.md)).
- `agents`: The project template moves from v0.234.0 to v0.238.0. The plan format, `/ship-plan`, `/run-issues`, `/run-feedback`, `/review-plan-diff`, `/run-epic` and the other planning and review commands change as the template's release notes list. The template's decision records ADR-0927 to ADR-0946 come with the update, under `docs/decisions/project-template/`.
- `agents`: The project template moves from v0.238.0 to v0.245.0. The plan format, `/ship-plan`, `/finish-plan`,
  `/run-issues`, `/run-feedback`, `/review-plan-diff`, `/plan-fable` and the other planning and review commands
  change as the template's release notes list, and the template's decision records ADR-0947 to ADR-0957 come with
  the update, under `docs/decisions/project-template/`. `.claude/settings.json` sets
  `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` to 4, so the deepest stage, three levels below the session, starts its own
  subagents, and the `plan-executor` subagent names the `sonnet` alias.
- `agents`: The project template moves from v0.245.0 to v0.252.0. The planning, review, ship, run and feedback commands
  change as the template's release notes list, and the template's decision records ADR-0958 to ADR-0970 and ADR-0972
  come with the update, under `docs/decisions/project-template/`.
- `agents`: Each agent tool loads each instruction file once. `CLAUDE.md` and `AGENTS.md` import nothing: Claude Code
  reads `AGENTS.md` and the instruction files through `.claude/rules/`, and Copilot loads the instruction files by
  their `applyTo` (project-template
  [ADR-0970](docs/decisions/project-template/0970-each-agent-tool-loads-each-instruction-file-once.md)).
- `ci`: `tag-release` queues every run instead of dropping a waiting one (project-template
  [ADR-0962](docs/decisions/project-template/0962-the-tag-workflow-queues-every-push-run.md)).
- `agents`: The project template moves from v0.252.0 to v0.255.0. The planning, review, ship, run and feedback
  commands change as the template's release notes list, and the template's decision records ADR-0971 and ADR-0973 to
  ADR-0978 come with the update, under `docs/decisions/project-template/`.
- `docs`: `CONTRIBUTING.md` says commits and pull request titles follow Conventional Commits.
- `aws-backup-bucket`: **Breaking:** The bucket keeps each backup for `default_retention_days`, 14 by default, and a day
  more at most: a lifecycle rule hides each object under `prefix` behind a delete marker once its Object Lock retention
  ends and deletes its version a day later, the monthly tier and its archive copy are gone, and the writer can no longer
  lengthen an object's retention. Rename `daily_prefix` to `prefix`, and drop `daily_expiration_days`, `monthly_prefix`,
  `monthly_archive_after_days` and `monthly_expiration_days`
  ([NCodeGroup/Identity#1278](https://github.com/NCodeGroup/Identity/issues/1278),
  [ADR-1557](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1557-the-hosted-platform-keeps-backups-for-at-most-14-days.md)).
- `cloudflare-zone`: **Breaking:** A zone publishes a null MX record and an SPF record that authorizes no sender
  unless `receives_mail` is `true`; set it for a zone whose Email Routing receives mail
  ([NCodeGroup/Identity#750](https://github.com/NCodeGroup/Identity/issues/750)).
- `aws-kms-key`: The key policy is written out as AWS's default, which lets the account's IAM policies grant access to
  the key, so a role's IAM policy, such as `aws-kms-roles-anywhere`'s, takes effect; a live key's plan shows no change
  ([NCodeGroup/Identity#1352](https://github.com/NCodeGroup/Identity/issues/1352)).
- `bootstrap`: The `default-branch` ruleset requires the `Configuration scan` check beside `validate`
  ([NCodeGroup/Identity#969](https://github.com/NCodeGroup/Identity/issues/969)).
- `external-secrets`: The controller, the webhook, the certificate controller and AWS's credential helper run from the
  platform's mirror, each image pinned by its publisher's digest
  ([#104](https://github.com/NCodeGroup/identity-platform/issues/104)).
- `ci`: The weekly `tool-pins` workflow also reports the `mirror-images` workflow's cosign, Grype and crane pins
  ([#104](https://github.com/NCodeGroup/identity-platform/issues/104)).

### Removed

- `ci`: The `Commit attribution` check and the `commit-msg` hook that stripped agent attribution, as
  project-template ADR-0018 decides; a clone that installed the hook removes it with
  `pre-commit uninstall -t commit-msg` ([#37](https://github.com/NCodeGroup/identity-platform/issues/37)).

### Fixed

- `docs`: Links to the library's decision records point at its `docs/decisions/` folder, and pending work at its
  issues, since the library moved its ADRs out of `docs/adr/` and replaced `BACKLOG.md` with GitHub issues
  ([ADR-1306](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1306-pending-work-is-tracked-as-github-issues-linked-by-address-in-repository-files.md)).
- `bootstrap`: The lock file records the components' current provider constraints (`cloudflare/cloudflare >= 5.13.0`,
  from `cloudflare-zone` v0.3.1) and every platform's checksums. `init -lockfile=readonly` warned that the lock file
  was out of date on every run.
- `global`: The lock file records every checksum the registry publishes for `cloudflare/cloudflare` 5.28.1.
  `init -lockfile=readonly` warned that the lock file was out of date on every run.
- `agents`: `build/agent-customizations.ps1` puts a split skill's part back with the indentation of its first line, so
  a part that starts with an indented list line matches its prompt; the tests cover both a part that keeps it and one
  that drops it.
- `agents`: `.template/Get-PlanState.ps1` names no pull request that an earlier plan closed on a branch of the same name
  ([NCodeGroup/project-template#1338](https://github.com/NCodeGroup/project-template/issues/1338)).
- `agents`: `.template/Publish-Release.ps1` starts the publishing workflow on a re-run after its dispatch failed
  ([NCodeGroup/project-template#1402](https://github.com/NCodeGroup/project-template/issues/1402)).
- `agents`: `.template/Publish-Release.ps1 -Notes` writes LF line endings on Windows and `-Find` skips a release a
  later commit reverted before it was tagged; the state script's `releasing` leaves out a version whose merge was
  reverted; the update's package lookups read `IsPackable` through MSBuild.
- `agents`: `.template/Update-Project.ps1` reads a relative `-TemplateClone` and shows its help through `Get-Help`
  again; `.template/apply-plan-step.mjs` fails on an edit in a shape the plan format doesn't give instead of
  skipping it; `.template/check-markdown.mjs` passes a list item that links a decision record when its text goes
  on below it; and `.template/Publish-Release.ps1` reads the repository's address again after a read fails
  without a 4xx status.
- `agents`: `.template/apply-plan-step.mjs` fails an edit whose verb is in lower case instead of skipping it, and `.template/check-default-branch.mjs` asks the remote for the default branch in a clone with no `origin/HEAD`.
- `ci`: `.github/workflows/code-review-pin.yml` passes actionlint.
- `agents`: A review whose reviewer failed counts as no review, a push run cancelled before it started stops
  nothing once a later run replaced it, and `Get-PlanState.ps1` reads a release tag another plan's merge took as
  absent (project-template
  [ADR-0955](docs/decisions/project-template/0955-a-push-run-cancelled-before-it-started-stops-nothing-once-a-later-run-took-its-place.md),
  [ADR-0957](docs/decisions/project-template/0957-a-review-whose-reviewer-failed-is-no-review.md)).

## [0.3.1] - 2026-10-28

### Added

- `docs`: This changelog. Every change adds its entries under `## [Unreleased]`, and a release moves them into its
  version's section, which becomes the release notes.
- `agents`: `/run-issues` runs in Copilot Chat and Copilot CLI as well as Claude Code.
- `docs`: Sections for v0.1.0, v0.2.0 and v0.3.0, taken from their GitHub release notes, so the changelog covers every
  release.
- `github-repository`: `allow_auto_merge` input, off by default. When set, a pull request can be put on auto-merge
  and merges once everything the default branch ruleset requires has passed.

### Changed

- `agents`: The plan-and-execute workflow follows project-template v0.37.0. `/ship-plan` titles and describes pull
  requests by this repository's pull-request protocol and files no follow-ups as issues.

## [0.3.0] - 2026-10-19

### Changed

- **Breaking:** `cloudflare-zone`: Universal SSL is always off (`cloudflare_universal_ssl_setting`), so the zone's CAA
  records are the only certificate authorities that can issue for it. Cloudflare otherwise publishes hidden CAA records
  for its own CAs. The token that applies the module needs *Zone → SSL and Certificates → Edit*, and the cloudflare
  provider must be `>= 5.13`.

## [0.2.0] - 2026-10-18

### Added

- `aws-github-oidc`: Every role requires the session name `gh-<run_id>-<run_attempt>` (`sts:RoleSessionName`), so
  CloudTrail ties each call to its workflow run.
- `github-repository`: The `repository_id` output.

### Changed

- **Breaking:** `aws-github-oidc`: `repository` is now `{ owner, owner_id, name, id }`. Trust policies match GitHub's
  immutable OIDC subject (`repo:<owner>@<owner_id>/<name>@<id>:<context>`), the default for repositories created after
  July 15, 2026; older repositories must opt in first.

## [0.1.0] - 2026-10-18

### Added

- `tags`: The shared tag set, rendered for each vendor.
- `aws-state-backend`: S3 bucket and KMS key for OpenTofu state.
- `aws-backup-bucket`: Object Lock bucket for database backups.
- `aws-kms-key`: Customer-managed KMS key.
- `aws-github-oidc`: IAM roles GitHub Actions assumes through OIDC.
- `cloudflare-zone`: DNS zone with DNSSEC, CAA, and DMARC.
- `github-repository`: Hardened repository: rulesets, Actions policy, environments.
- `modules`: Every component requires OpenTofu 1.13 or later.
- `modules`: Stateful components default to `deletion_protection = true`.

[unreleased]: https://github.com/NCodeGroup/identity-platform/compare/v0.4.0...HEAD
[0.4.0]: https://github.com/NCodeGroup/identity-platform/compare/v0.3.1...v0.4.0
[0.3.1]: https://github.com/NCodeGroup/identity-platform/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/NCodeGroup/identity-platform/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/NCodeGroup/identity-platform/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/NCodeGroup/identity-platform/releases/tag/v0.1.0
