### Changed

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
