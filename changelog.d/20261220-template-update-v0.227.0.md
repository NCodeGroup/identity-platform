### Added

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

### Changed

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

### Fixed

- `agents`: `.template/Publish-Release.ps1 -Notes` writes LF line endings on Windows and `-Find` skips a release a
  later commit reverted before it was tagged; the state script's `releasing` leaves out a version whose merge was
  reverted; the update's package lookups read `IsPackable` through MSBuild.
