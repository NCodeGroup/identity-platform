### Changed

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
