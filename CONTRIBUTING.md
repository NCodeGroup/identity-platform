# Contributing to identity-platform

Issues and discussion are welcome, and code is by invitation while the design settles: we don't assign issues, and a
pull request from outside the maintainers is merged only when a maintainer asked for it. [README.md](README.md) explains
the project, and [AGENTS.md](AGENTS.md) holds the rules every change follows, for people and coding agents alike.
Report a vulnerability privately instead, as [SECURITY.md](SECURITY.md) says. Everyone taking part follows the
[Code of Conduct](CODE_OF_CONDUCT.md); [GOVERNANCE.md](GOVERNANCE.md) says who decides what, and
[ROADMAP.md](ROADMAP.md) where the project is going. When the maintainers decline an issue, close a pull request or
answer a request to be assigned an issue, they post the reply [docs/replies.md](docs/replies.md) holds for it. This
file, [SECURITY.md](SECURITY.md), the Code of Conduct and [GOVERNANCE.md](GOVERNANCE.md) take precedence over the
defaults in the `.github` repository of the organization that owns this one, which cover the organization's
repositories that have none of their own.

## Prerequisites

A GitHub Codespace or a dev container has Git, PowerShell 7 and the tools below, which
[.devcontainer/devcontainer.json](.devcontainer/devcontainer.json) and
[build/Install-Tools.ps1](build/Install-Tools.ps1) install when it is created, and has run the Set Up commands, the
hooks unless `core.hooksPath` is set. Elsewhere, you need:

- Git, and PowerShell 7.6 or later (`pwsh`), in which every command here runs from the repository root.
- OpenTofu (through `tenv`), `terraform-docs`, `gitleaks` and `pre-commit`, installed as the README's
  [Working locally](README.md#working-locally) section says.
- On Windows, `git config --global core.longpaths true`, once: a Claude Code plan's worktree under
  `.claude/worktrees/` can pass Windows' 260-character path limit.

## Set Up

Once in each clone, run `tenv tofu install` and `pre-commit install`; the dev container runs the first, and the second
unless `core.hooksPath` is set. The hooks run gitleaks, `tofu fmt` and terraform-docs on every commit. Leave
`core.hooksPath` unset: pre-commit refuses to install while it is set. A clone that installed the hooks before the
project template dropped its attribution hook removes the stale one with `pre-commit uninstall -t commit-msg`.

## Build and Test

There is no build. Before you push, run the [local checks](AGENTS.md#local-checks) in `AGENTS.md`: the PowerShell tests
under `build/tests/`, `tofu fmt -check -recursive`, `init -backend=false`, `validate` and `test` for each component and
root you changed, and the `terraform-docs --output-check` commands. The `validate` workflow runs the same checks on
every pull request, and `main` requires it to pass.

Never run `tofu plan`, `apply` or anything else that reaches live state: CI plans every pull request and applies after
merge, and [`live/bootstrap`](live/bootstrap) is applied by the owner.

## Make a Change

1. Pending work and decisions live in the library repository: its
   [issues](https://github.com/NCodeGroup/identity/issues) and
   [`docs/decisions/`](https://github.com/NCodeGroup/identity/tree/main/docs/decisions). A change consumers can
   observe, such as a component's inputs or outputs, a forced replacement or a live root's resources, starts as an
   issue there, and its decision is recorded as an ADR there before or with the pull request that builds it. Report a
   bug or ask a question there too.
2. Work on a short-lived branch from `main`.
3. Add an entry for each change consumers can see to a file of its own in `changelog.d/`, as
   [changelog.d/README.md](changelog.d/README.md) says, in the
   [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/) format: each starts with the component, root or area
   in backticks, and a breaking one with `**Breaking:**`. A fold moves the entries into [CHANGELOG.md](CHANGELOG.md):
   into `## [Unreleased]` when a template update or a person runs it between releases, and into a version's section
   once that version is tagged, as the README's [Releasing](README.md#releasing) section says.
4. Open a pull request into `main`, titled and described as the
   [pull-request protocol](.github/instructions/identity-platform.instructions.md#pull-requests) says: a conventional
   commit title, then **Why**, **Changes**, **Verified** and, for a change under `live/`, the expected deploy plan.
   `main` takes changes only through squash-merged pull requests: a maintainer merges yours once `validate` passes.

## Commit Messages

Write the first line of each commit as `type(scope): description`, as
[Conventional Commits](https://www.conventionalcommits.org/) says: the type is one of `build`, `chore`, `ci`, `docs`,
`feat`, `fix`, `perf`, `refactor`, `revert`, `style` and `test`, and the line has at most 100 characters. The pull
request's title follows the same rule, as the
[pull-request protocol](.github/instructions/identity-platform.instructions.md#pull-requests) says, and it becomes the
squash commit's subject. `.githooks/commit-msg` checks the rule where `core.hooksPath` is `.githooks`; this repository
leaves `core.hooksPath` unset for pre-commit, so the hook doesn't run here and review checks the first line instead
([the decision that commit subjects and pull request titles follow Conventional Commits](docs/decisions/project-template/0978-commit-subjects-and-pull-request-titles-follow-conventional-commits.md)).

## Commit Attribution

Commits record the people who wrote them, so avoid AI agent attribution: don't add a `Co-authored-by:` trailer naming
an AI agent (Copilot, Claude or any other), a `Claude-Session:` trailer or a "Generated with" line; say which tools
helped in the pull request instead. A squash merge copies the branch commits' trailers, and the pull request's title
and description, into its one commit on `main`, so keep such lines out of all of them. Nothing checks for them or
blocks a commit, push or pull request that has them: whoever merges reads the title and description first.
[The decision](docs/decisions/project-template/0018-agent-attribution-is-avoided-not-enforced.md) says why.

## Conventions

[AGENTS.md](AGENTS.md) is the index of the conventions: the instruction files it lists, the OpenTofu conventions, and
the project template's decisions in [docs/decisions/](docs/decisions/README.md). Read the ones your change touches. It
also says which files the project template owns: template updates replace them, so never edit them.

## AI-Assisted Work

Most changes here are planned and executed with coding agents: a frontier model plans each change into `PLAN.md`, and
a cheaper one executes it one verified step at a time. [README.md](README.md#working-with-agents) and
[AGENTS.md](AGENTS.md#plan-and-execute-workflow) list the commands. The agents follow the rules above, and so does a
change written by hand.

## Maintainers and Scope

The repository's owners maintain identity-platform: they review pull requests, merge them and tag releases.
identity-platform covers what [README.md](README.md) describes; a change outside that starts as an issue in the
library repository.
