### Added

- `agents`: `.template/Get-PlanState.ps1 -ProtectedPathsList` prints the Markdown list of the protected paths a branch
  changes, and `/ship-plan` copies it into the pull request's `Protected paths changed:` line
  ([NCodeGroup/project-template#1182](https://github.com/NCodeGroup/project-template/issues/1182)).
- `agents`: A pull request whose plan names in its Goal, by its URL, each failed run it fixes is recommended, and under
  `merge: auto` landed, without re-running those runs (project-template
  [ADR-0912](docs/decisions/project-template/0912-a-pull-request-whose-plan-fixes-the-failed-runs-lands-while-the-line-is-stopped.md)).

### Changed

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

### Fixed

- `agents`: `build/agent-customizations.ps1` puts a split skill's part back with the indentation of its first line, so
  a part that starts with an indented list line matches its prompt; the tests cover both a part that keeps it and one
  that drops it.
- `agents`: `.template/Get-PlanState.ps1` names no pull request that an earlier plan closed on a branch of the same name
  ([NCodeGroup/project-template#1338](https://github.com/NCodeGroup/project-template/issues/1338)).
