### Added

- `agents`: `.github/copilot/settings.json` starts Copilot CLI on the Sonnet model without a `/model` step and adds
  no `Co-authored-by: Copilot` trailer (project-template
  [ADR-0947](docs/decisions/project-template/0947-coordinators-stay-thin-stages-run-in-fresh-contexts-and-code-does-the-mechanics-and-the-waiting.md),
  [ADR-0948](docs/decisions/project-template/0948-copilot-clis-co-author-trailer-stays-off-too.md)).
- `agents`: `.template/watch-pull-requests.mjs` waits on pull requests and on a commit's Actions runs with no model
  turns, so `/run-issues`, `/run-feedback`, `/run-epic` and `/ship-plan` spend a turn only when something happens.
- `agents`: A Claude Code command longer than one read is split into `.claude/commands/<command>.md` and
  `.claude/command-parts/<command>/` (project-template
  [ADR-0953](docs/decisions/project-template/0953-a-claude-code-command-longer-than-one-read-is-split-as-a-skill-is.md)).

### Changed

- `agents`: The project template moves from v0.238.0 to v0.245.0. The plan format, `/ship-plan`, `/finish-plan`,
  `/run-issues`, `/run-feedback`, `/review-plan-diff`, `/plan-fable` and the other planning and review commands
  change as the template's release notes list, and the template's decision records ADR-0947 to ADR-0957 come with
  the update, under `docs/decisions/project-template/`. `.claude/settings.json` sets
  `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` to 4, so the deepest stage, three levels below the session, starts its own
  subagents, and the `plan-executor` subagent names the `sonnet` alias.

### Fixed

- `ci`: `.github/workflows/code-review-pin.yml` passes actionlint.
- `agents`: A review whose reviewer failed counts as no review, a push run cancelled before it started stops
  nothing once a later run replaced it, and `Get-PlanState.ps1` reads a release tag another plan's merge took as
  absent (project-template
  [ADR-0955](docs/decisions/project-template/0955-a-push-run-cancelled-before-it-started-stops-nothing-once-a-later-run-took-its-place.md),
  [ADR-0957](docs/decisions/project-template/0957-a-review-whose-reviewer-failed-is-no-review.md)).
