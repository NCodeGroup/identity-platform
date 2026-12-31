# Agent guide — identity-platform

Infrastructure as code for the hosted [NCode.Identity](https://github.com/NCodeGroup/Identity) platform at
`ncodeid.net`: reusable OpenTofu components and the live configuration of the platform's own environments. The
repository is public on purpose and never holds credentials, state, plans, or backups. The [README](README.md) is the
full description — layout, components, live roots, environments, conventions, and local setup.

## Outside Contributions

For an agent working for someone without write access to this repository. First read the contribution policy at the
top of [CONTRIBUTING.md](CONTRIBUTING.md); it is `curated`. Code is by invitation: open no pull request unless a
maintainer asked for it on its issue, and post no comment that only claims an issue. A person may file an issue in
their own words.

## Instructions

Read each file listed here. GitHub Copilot reads this file and loads every `.github/instructions/*.instructions.md` file
on its own, by its `applyTo`. Claude Code reads this file and the template's instructions through
[`.claude/rules/agents.md`](.claude/rules/agents.md), and each of this repository's own instruction files through a rule
file of its own beside it. Name an instruction file here by its path, never with an `@`, which would load it twice; give
a new one an `applyTo` and a rule file. Where this repository's files and the template's differ, this repository's win.

- `.github/instructions/project-template.instructions.md` — the plan-then-execute workflow and base conventions, from
  the [project template](https://github.com/NCodeGroup/project-template). Template updates replace it; never edit it.
- `.github/instructions/identity-platform.instructions.md` — posture, security defaults, the no-live-infrastructure
  rule, where knowledge lives, commit attribution, and the pull-request protocol. `.claude/rules/identity-platform.md`
  imports it.
- `.github/instructions/opentofu.instructions.md` — OpenTofu conventions; read it before editing `*.tf` or
  `*.tftest.hcl` files. `.claude/rules/opentofu.md` points Claude Code at it.
- `docs/decisions/project-template/` — the project template's decision records; read the ones a change touches.
  The overrides under [Rules and conventions](#rules-and-conventions) take precedence.

## Layout

| Path                    | Holds                                                                                                                                |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------ |
| `modules/<component>/`  | One concern each, no platform-specific defaults, tested with mocked providers                                                        |
| `kubernetes/`           | `components/<name>/`: in-cluster components Flux reconciles, one Kustomize directory each                                            |
| `live/<root>/`          | Roots for the platform's environments; `bootstrap` is applied by hand, `global` by CI                                                |
| `.github/workflows/`    | `validate` and its `Configuration scan` (required), `deploy` (plan; apply on merge), `ci`, `codeql`, `code-review`, `scorecard`, `tag-release`, `template-update`, `tool-pins`, `mirror-images` (copies and signs third-party images) |
| `.github/instructions/` | Scoped coding conventions, auto-applied by path                                                                                      |
| `.claude/`              | Claude Code commands, hooks, rules, `plan-executor` agent, and settings; template-owned except settings and the project's rules      |
| `.template/`            | Project-template scripts such as `Update-Project.ps1` and `Get-PlanState.ps1`; template-owned                                        |
| `docs/`                 | `decisions/project-template/`: the template's decision records, template-owned; architecture, assurance and reply pages              |

## Rules and conventions

- Decisions and pending work live in the library repository — its
  [`docs/decisions/`](https://github.com/NCodeGroup/Identity/tree/main/docs/decisions) and
  [issues](https://github.com/NCodeGroup/Identity/issues).
- This repository overrides three of the project template's decisions in `docs/decisions/project-template/`, as the
  library's
  [ADR-1502](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1502-code-a-self-hoster-could-use-is-public-and-identity-holds-the-products-and-platforms-decisions.md)
  decides:
  - project-template ADR-0013: `main` takes only squash merges, with linear history, not merge commits or rebases, so
    each pull request's title and body become its one commit on `main`; nothing checks that commit for agent
    attribution (project-template ADR-0018), so the pull-request protocol keeps it out of the title, the body and the
    branch's commits
    ([Pull requests](.github/instructions/identity-platform.instructions.md#pull-requests)).
  - project-template ADR-0007: pending work is an issue in the library repository, not here, and `/ship-plan` files a
    plan's follow-ups there.
  - project-template ADR-0010: a change consumers can observe starts as a library issue, and its decision is recorded
    as a library ADR before or with the pull request, not in `docs/decisions/`; `/analyze-decision`, which writes a
    record there, isn't used here.

  [Where knowledge lives](.github/instructions/identity-platform.instructions.md#where-knowledge-lives) states the
  rule.

## Local checks

Install the tools once as described in the README's [Working locally](README.md#working-locally) section (`tenv`,
`terraform-docs`, `gitleaks`, `trivy`, `pre-commit`); the dev container installs them when it is created. The
[`validate`](.github/workflows/validate.yml) workflow runs these on every pull request; run the same before opening one:

```powershell
pwsh -NoProfile -File .\build\tests\agent-customizations.tests.ps1
pwsh -NoProfile -File .\build\tests\tofu-strict.tests.ps1
pwsh -NoProfile -File .\build\tests\install-tools.tests.ps1
pwsh -NoProfile -File .\build\tests\tool-pins.tests.ps1
pwsh -NoProfile -File .\build\tests\mirror-images.tests.ps1

tofu fmt -check -recursive

# Each component under modules/, and each root under live/ (add -lockfile=readonly to a live root's init).
.\build\tofu-strict.ps1 -chdir=modules/<name> init -backend=false
.\build\tofu-strict.ps1 -chdir=modules/<name> validate
.\build\tofu-strict.ps1 -chdir=modules/<name> test

# The generated README sections are current.
terraform-docs --config .terraform-docs.yml --recursive --recursive-path modules --recursive-include-main=false --output-check .
terraform-docs --config .terraform-docs.yml --recursive --recursive-path live --recursive-include-main=false --output-check .

# Each in-cluster component builds.
kubectl kustomize kubernetes/components/<name>

# The Configuration scan check: every finding fails it unless a #trivy:ignore:<ID> line, below a comment that says
# why, suppresses it.
trivy config --skip-check-update --tf-exclude-downloaded-modules --misconfig-scanners terraform,kubernetes --exit-code 1 .
```

A warning fails `validate` like an error. OpenTofu exits 0 on a warning, so `init`, `validate` and `test` run through
[`build/tofu-strict.ps1`](build/tofu-strict.ps1), which exits 1 when tofu prints one; a plain `tofu validate` can pass
locally where `validate` fails.

`validate` also rejects a `source` under `live/` that is not a registry module or a released component
(`git::https://github.com/NCodeGroup/identity-platform.git//modules/<name>?ref=vX.Y.Z`). After changing variables or
outputs, regenerate the docs (the same `terraform-docs` commands without `--output-check`); after changing a live root's
providers, record lock-file checksums with the `tofu providers lock` command in the README.

## Landing

How `/ship-plan` lands a reviewed plan. `integrate`: `pull-request` pushes the plan's branch and opens a pull request;
`direct` pushes to the default branch. `release`: `none`; `tag` tags the plan's `Release:` version, or the next free one
when another plan landed it first, and a plan has that line only when it changes something a release ships, such as the
product's code, its package's readme or its build, so one that changes only site pages, CI, decision records, tests or
repository docs lands with no tag and no release (ADR-0032 in `docs/decisions/project-template/`); when this project's
releases ship something else, say what under [Rules and conventions](#rules-and-conventions); `tag+release` also
publishes a release from that version's section of `changelog`. On GitHub, `.github/workflows/tag-release.yml` tags and
publishes it as the pull request merges, from the `Release:` line `/ship-plan` writes in its description or the
changelog's newest section, and for a .NET library starts `.github/workflows/publish.yml`; where the project builds a
container image, it also starts `.github/workflows/publish-image.yml`, which pushes each container image to the GitHub
container registry and records them on the release (ADR-0071 in `docs/decisions/project-template/`); `/ship-plan` run
after the merge does only what that workflow didn't. `changelog`: the file every plan's changelog step writes, the last
step or, in a template update's plan, the one right before the gate, in the Keep a Changelog format, `CHANGELOG.md` by
default; where `changelog.d/README.md` exists, each plan's changelog step writes its entries to a file of its own in
`changelog.d/` instead, as that file says, and a release or `.template/Publish-Release.ps1 -Fold` writes them into this
file (ADR-0081 in `docs/decisions/project-template/`). `pre-release`: `untracked` keeps the project pre-release until a
version tag of 1.0.0 or later: nothing it released or stored has a reader that must keep working, so every text
describes the product as it is, the changelog's `## [Unreleased]` is a catalog of what the product does that each plan
edits in place, and a breaking change needs no deprecation or migration path, as ADR-0015 in
`docs/decisions/project-template/` says; `tracked`, the default when the line is missing, tracks every change from the
first release, for a project whose releases or stored data already have readers. `draft`: `no`, the default when the
line is missing, which a template update never changes, so a project lands as it did; `yes` opens every pull request as
a draft, as `/ship-plan draft` does, and a new project that runs NCode Review starts with it, since it reviews and
approves a draft too, so marking it ready is the person's review; where NCode Review's approver is set up, which is
where `.github/workflows/code-review.yml` passes `approve: true` and `approver-private-key` and the repository's
`code-review` environment holds `NCODE_REVIEW_APPROVER_PRIVATE_KEY`, the NCode Review Approver submits that approval,
and it meets the ruleset's required approval, of the last push, with one writer too; elsewhere NCode Review's own app
approves, which counts for Scorecard but meets no required approval, which only someone with write access other than the
author can give (ADR-0022, ADR-0034 and ADR-0036 in `docs/decisions/project-template/`); and `/run-issues` opens its
pull requests as drafts either way. Under either value, `/ship-plan` also opens the pull request of a plan with a
`- Hold:` line under its Decisions as a draft. `merge`: `person`, the default when the line is missing, which a template
update never changes, so a person merges every pull request (ADR-0006); `auto` has `/run-issues`, `/run-issues-all-in`
and `/run-feedback` land a clean pull request themselves once `.template/Test-MergeGate.ps1 -Landing` finds the merge
gate complete: they resolve only the threads ADR-0066 lets them, mark it ready and turn on auto-merge, never press
merge, and after the merge run `/finish-plan` and wait for every Actions run on the merge commit, and a failed run, or a
workflow whose `push` trigger takes the merge commit and that has no run on it two hours after the commit landed, stops
every agent's landing here until the default branch is green again (ADR-0064, ADR-0065, ADR-0067 and ADR-0080 in
`docs/decisions/project-template/`); `.template/Get-PlanState.ps1` prints any other value as `merge=invalid`, and
`merge=unenforceable` where GitHub refuses the rulesets the repository's merge gate needs, as for a private repository
on GitHub Free, and the commands land both as `person` does. No run lands a pull request whose description has a `Hold:`
line, which `/ship-plan` writes for each check a plan leaves to a person before the merge: that person makes it, marks
the pull request ready and merges it (ADR-0943). Under every value, they recommend no merge while an Actions run on the
default branch's newest commit has failed, or a workflow whose `push` trigger takes that commit has no run on it two
hours after it landed (ADR-0067 and ADR-0080). A pull request whose plan names in its Goal, by its URL, each failed run
as a run it fixes is the one exception: they recommend it, and land it under `auto`, without re-running those runs.
`follow-ups`: `issues` files a plan's follow-ups as issues in this repository; `<owner/repo>` files them in that
repository; `none` files none, and `/ship-plan` lists them for you to record. `follow-up-label`: the label those issues
get, `follow-up` by default; write a name with spaces as it is, such as `tech debt`. `gate`: `none`; a command, such as
`./build/dod.ps1 -Fast`, that `/ship-plan`, `/run-issues`, `/address-feedback` and `/run-feedback` run from the
repository root before each push, stopping when it exits non-zero or changes a file. `protect`: `none`; `hook` makes
`.githooks/pre-push` refuse any push to the default branch, for a host that can't require pull requests, such as a
private repository on GitHub Free. `pr-format`: `none`; `<file>#<heading>`, such as `AGENTS.md#Pull requests`, names the
section that sets the title and description of the pull requests `/ship-plan` opens, which still end with their `Closes`
lines. `review-bots`: the review bots, by login and separated by commas, whose findings `/run-issues`,
`/address-feedback` and `/run-feedback` may fix, `ncode-review` by default, or `none`; `/run-issues` and `/run-feedback`
judge every one of NCode Review's findings, whatever its severity, and fix each that holds, and a bot's finding alone
never changes CI, the template, agent configuration, the build or the dependencies: `/address-feedback` and
`/run-feedback` change them only when you approve it in their start question. `max-review-rounds`: `3`; after that many
rounds of review feedback on a pull request, `/run-issues` and `/run-feedback` comment no further `/review` after a push
of fixes, so NCode Review isn't asked to review them again, and still fix and answer every finding; a push that only
merges the default branch in, such as a renumber or merge step's, counts as no round, and they and `/ship-plan` follow
it with `/review` whatever the rounds, because the ruleset's approval must be of the last push; they recommend the merge
once every finding is fixed, declined or answered and the review of the last push they asked for is in. `board`: `none`;
`<owner>/<number>`, such as `NCodeGroup/7`, names the GitHub Project whose Status columns, Backlog, Ready, In progress,
In review and Done, show this project's stories, as ADR-0042 in `docs/decisions/project-template/` says:
`/triage-issues` moves a ready story to Ready, a plan snapshot moves its issues to In progress, `/ship-plan` moves them
to In review when it opens the pull request, and the board's own workflows move them to Done. The project template's
`tools/kanban-board.mjs` sets a board up and prints this line. Each move needs the `gh` token's `project` scope, and a
move that fails is reported and stops nothing. `planning`: `none`; `<owner/repo>`, such as `NCodeGroup/planning`, names
the organization's private planning repository, which holds the epics that span repositories and the planning that isn't
public, while this repository's stories are filed here as sub-issues of those epics, as ADR-0057 in
`docs/decisions/project-template/` says; with `none`, this project's epics stay in this repository.
`/decompose-issue <owner/repo>#<number>` splits an epic there into stories filed where their files are, and
`.template/Get-PlanState.ps1` prints a value that is neither `none` nor a plain `<owner/repo>` as `planning=invalid`.
`prelude`: `none`; one PowerShell command that sets up the shell the workflow's commands run in, such as
`./build/env.ps1`, a script in the repository, or `nvs use 26`, to put a tool installed through a version manager on
`PATH`. `/ship-plan`, `/run-issues`, `/address-feedback` and `/run-feedback` run it before the gate, and executors and
coordinators before each Done-when command, dot-sourced in the same PowerShell; a plan names it under Context for the
executor, so no step repeats it. When it fails, they stop and show its error. Write it on one line, without a leading
`. ` or `& ` operator, a `#` comment, or `;`, `|`, `&`, `&&` or `||`; `.template/Get-PlanState.ps1` prints any other
value as `prelude=invalid`, and `/ship-plan` stops on it. `template-feedback`: `NCodeGroup/project-template`; the
repository where every command and prompt the template ships, except `execute-step`, files each problem its run met with
a shipped command, script or file, as an issue labelled `feedback` that describes the shipped text alone, since that
repository is public, or comments on an open one that covers it; `none` files none, and the run lists them in its reply
instead; the lessons a run learns about this project go where `follow-ups` says (ADR-0092 in
`docs/decisions/project-template/`). `.template/Get-PlanState.ps1` prints a value that is neither `none` nor a plain
`<owner/repo>` as `template-feedback=invalid`. `/run-issues` runs only when the host requires pull requests into the
default branch, or `protect` is `hook` and the hooks are enabled.

In this repository, `main`'s ruleset requires pull requests, so `protect` stays `none`. `release` stays `none`: a
release tags components, by hand and only when the user asks, publishes the notes that
`./.template/Publish-Release.ps1 -Notes` writes, and a pull request then folds the release's entries, from the entry
files in [`changelog.d/`](changelog.d/README.md) and the lines `## [Unreleased]` gained, into the new version's
section of [`CHANGELOG.md`](CHANGELOG.md) ([Releasing](README.md#releasing)). Between releases, a template update's
plan folds the entry files into `## [Unreleased]` (project-template ADR-0087).
Changelog entries are written for whoever consumes the components and roots: each starts with the component, root or
area (`ci`, `agents`, `docs`) in backticks, and a breaking one with `**Breaking:**`. `pr-format` names the
[pull-request protocol](.github/instructions/identity-platform.instructions.md#pull-requests), which sets each pull
request's title and description. `follow-ups` names `NCodeGroup/Identity`, because pending work is an issue in the
library repository, not here. `gate` stays `none`: the `validate` workflow runs the [local checks](#local-checks) on
every pull request.
`review-bots` names `ncode-review`, the bot [`code-review`](.github/workflows/code-review.yml) runs, and `prelude` stays
`none`: the tools are on `PATH` once [Working locally](README.md#working-locally) installs them. `pre-release` is
`tracked`: the components have released versions that the live roots consume. `draft` is `yes`: a pull request opens as
a draft, and marking it ready is the maintainer's review. `board` and `planning` stay `none`: the platform's pending
work is issues in the library repository, as `follow-ups` says. Problems with the template's shipped text go to
`NCodeGroup/project-template`, where it is fixed, so `template-feedback` stays the default.

- integrate: pull-request
- release: none
- changelog: CHANGELOG.md
- pre-release: tracked
- draft: yes
- merge: auto
- follow-ups: NCodeGroup/Identity
- follow-up-label: follow-up
- gate: none
- protect: none
- pr-format: .github/instructions/identity-platform.instructions.md#Pull requests
- review-bots: ncode-review
- max-review-rounds: 3
- board: none
- planning: none
- prelude: none
- template-feedback: NCodeGroup/project-template

## Plan-and-execute workflow

Multi-step changes run as **plan-and-execute**
([ADR-1170](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1170-agent-work-is-planned-on-claude-opus-and-executed-step-by-step-on-claude-sonnet.md)):
Claude Opus plans into a root `PLAN.md`, Claude Sonnet 5.5 executes it one verified step at a time, and any step that
needs a decision comes back to Opus to be re-planned. Planning and re-planning run on Opus and every other stage on
Sonnet, so start a coordinating command, such as `/run-issues`, on Sonnet (ADR-0097 in
`docs/decisions/project-template/`).

- **VS Code** (session target Local): pick the **Copilot Planner** agent **and Claude Opus 5.5 in the model picker** —
  in a Local session, choosing an agent from the picker keeps the selected model (an agent file's `model` applies to it
  only as a subagent, and each handoff button selects its own). Review `PLAN.md`, then either **Run all steps with
  subagents** (the Copilot Orchestrator on Sonnet delegates each step to a Copilot Implementer subagent (Sonnet), runs
  the step's check, and hands each step that comes back to a Copilot Planner subagent (Opus) to re-plan — its agent file
  grants the subagent tool, so nothing needs enabling) or step through with **Execute next step** and **Re-plan with the
  planner**. Finish with **Review the work** (Sonnet) and execute the fix steps it queues. The planning prompts —
  `/plan-feature`, `/plan-bugfix`, `/plan-refactor`, `/plan-tests`, `/plan-migration`, `/plan-performance`,
  `/plan-security`, `/plan-docs`, `/plan-issue`, `/plan-template-update`, and `/handoff-plan` after planning in
  conversation — select Opus themselves but run in the built-in Agent, which has no handoff buttons: continue by picking
  **Copilot Orchestrator** with Sonnet and asking it to execute `PLAN.md`. Land the reviewed plan with `/ship-plan`, and
  run `/finish-plan` after the merge.
- **Copilot CLI:** start on Opus — `copilot --model claude-opus-5.5 --reasoning-effort high` — for `/plan-feature …`,
  then switch with `/model claude-sonnet-5.5` for `/orchestrate-plan` (delegates each step to the `plan-executor` agent
  on Sonnet and each re-plan to the `planning-stage` agent on Opus), `/review-plan-diff`, `/ship-plan` to open the pull
  request, and `/finish-plan` after the merge. `/run-issues` runs here too, and in a Local session in Copilot Chat:
  without approval prompts (`/allow-all`; Bypass Approvals or Autopilot), it runs each entry in its own worktree, two at
  once by default or up to five with `parallel:<n>`.
- **VS Code (session target Copilot):** use the same skills as Copilot CLI. Select **Claude Opus 5.5** before planning
  and **Claude Sonnet 5.5** before orchestration or review. Skills use the session's selected model; they cannot switch
  it using the corresponding Local prompt's metadata. Execution uses the delegated executor, or the model selected
  before invoking `/execute-step` directly. If the Sonnet executor is unavailable in the session, select an available
  lower-cost model, execute one step, then return to the planner for verification or re-planning. Do not hand-edit
  generated agents to work around session-specific model availability.
- **Claude Code:** a planning command (`/plan-feature …`, `/plan-migration …`) plans in a worktree under
  `.claude/worktrees/<name>/`; `/orchestrate-plan` runs each step on the `plan-executor` subagent (Sonnet 5.5) and each
  re-plan on an Opus subagent, `/review-plan-diff` reviews, `/ship-plan` opens the pull request as [Landing](#landing)
  says, and `/finish-plan` cleans up after the merge; `/continue-plan` shows where each open plan stands and what to run
  next. `/run-issues` takes issues from planning to a draft pull request, two at once by default or up to five with
  `parallel:<n>`, each in its own worktree, watches each pull request and fixes what holds it back, and, under
  `merge: auto` in [Landing](#landing), lands each one itself once the merge gate is complete; under `merge: person` it
  lands each once you merge it. See [`CLAUDE.md`](CLAUDE.md).
- **Issues and template updates:** `/plan-issue #42` plans one issue, choosing the kind of plan from its labels;
  `/triage-issues <filter>` lists the open issues ready to plan and changes nothing; `/plan-template-update` plans the
  next project-template update from a trial run on a clone. The commands exist in all three runtimes.
- **Review feedback and conventions:** `/address-feedback <pull request>` answers every open review thread and comment
  on one pull request and pushes the fixes it judges sound, and `/run-feedback <pull request>` repeats that round, about
  every minute while a check run or a review is pending and up to every five minutes while nothing moves, until the pull
  request merges or closes; `/audit-conventions` sweeps the codebase, or the part a request names, against `AGENTS.md`,
  its instruction files and the decision records, and ranks what doesn't follow them without changing a file (each in
  all three runtimes). The weekly `template-update` workflow opens a `template-update` issue when a newer
  project-template version is out; `/plan-issue` plans it.
- **Work on a branch.** The orchestrator commits a checkpoint per step; the squash merge folds them, and the pull
  request title and body supply the commit on `main`.
- **Done-when commands** prove one step with a local check — for example `tofu -chdir=modules/<name> test` after a
  one-time `init -backend=false`, `tofu fmt -check -recursive`, or a `terraform-docs … --output-check .` — never
  `tofu plan` or anything else that reaches live state. A `run` block that asserts the new behavior makes the best
  check: it fails until the step is done.
- **Split across releases.** A change to a component and its adoption by a live root are separate plans and pull
  requests, with a release tag between them ([Releasing](README.md#releasing)).
- **`PLAN.md` is transient:** it stays untracked in the plan's worktree; the pull-request protocol in
  [`identity-platform.instructions.md`](.github/instructions/identity-platform.instructions.md) promotes its Decisions
  before the pull request opens, and `/finish-plan` deletes it after the merge.
- The agents, prompts, skills and Claude Code commands under `.github/` and `.claude/` come from the
  [project template](https://github.com/NCodeGroup/project-template) and are **template-owned**: never hand-edit them;
  `.\.template\Update-Project.ps1` updates them to the template's newest release. Repository rules belong in the
  instruction files, which every agent in the loop already loads.

### Local and Copilot customizations

**Both session targets are intentionally supported.** The 31 workflow pairs under
[`.github/prompts/`](.github/prompts/) and [`.github/skills/`](.github/skills/) are runtime adapters, not unfinished
migration work. Local prompts retain their agent/model/tool selections; Copilot skills use the session model.
Duplicate commands in Local's slash menu and automatic skill selection are accepted behaviors. Skill descriptions
and workflow instructions guide appropriate use; they do not enforce permissions.

The [customization validator](build/agent-customizations.ps1) checks counterpart names, descriptions and ordered bodies,
allowing only argument syntax, relative Markdown-link depth, line endings and outer whitespace differences. A skill the
template splits into parts, in a `references/` folder beside its `SKILL.md`, is read as the installer wrote it: the
validator drops the skill's note and list of parts, puts each part where the one line that names it stands, keeping the
indentation of the part's first line, and rejects a part that no line names. It rejects prompt-only settings and
invocation-control flags in skills. The [fixture tests](build/tests/agent-customizations.tests.ps1) cover the real pairs
and success/failure fixtures, and run first in `validate`, before infrastructure setup. These scripts mirror the
library's tooling; keep them synchronized when changing the shared validation contract. Run the tests after each
template update.

**Do not bulk-migrate these prompts.** Copilot's migration banner identifies prompt files it does not read, but the
matching skills already exist. Use **Ignore** for the workspace **Convert Prompt to Skills** group;
**Show Ignored Migrations** restores it. Generic conversion drops agent/model/tool selection and adds
`disable-model-invocation: true`, which is outside the supported skill configuration. User-profile migration entries
are separate and must be reviewed individually. The rationale and completed decision are in the library's
[ADR-1170](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1170-agent-work-is-planned-on-claude-opus-and-executed-step-by-step-on-claude-sonnet.md#dual-runtime-customization-contract);
no upstream fix is required to support either runtime.
