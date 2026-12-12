### Added

- `agents`: `/plan-fable <request>` plans any kind of work on the Fable model, and `/replan-fable N` re-plans a step
  that still comes back after two Opus re-plans; a person starts each in Claude Code, each stops when the session
  isn't on Fable, and neither has a Copilot version (project-template
  [ADR-0908](docs/decisions/project-template/0908-a-person-starts-plan-fable-and-replan-fable-to-plan-on-fable.md)).

### Changed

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
