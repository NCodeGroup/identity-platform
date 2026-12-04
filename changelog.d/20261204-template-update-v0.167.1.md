### Changed

- `agents`: The project template moves from v0.166.0 to v0.167.1. `/run-epic` asks once, before its first action,
  whether to run one pass or run on autopilot, passes back to back until the epic closes or every story left waits
  on a person, and `mode:pass` or `mode:autopilot` in the request answers it up front; a pull request that a renumber
  or merge step merged `main` into lands by a squash here, never by rebasing (project-template
  [ADR-0088](docs/decisions/project-template/0088-the-epic-runner-asks-once-whether-to-run-one-pass-or-run-on-autopilot.md),
  [ADR-0089](docs/decisions/project-template/0089-a-pull-request-holding-a-merge-of-the-default-branch-never-lands-by-rebasing.md);
  [NCodeGroup/project-template#776](https://github.com/NCodeGroup/project-template/issues/776),
  [#778](https://github.com/NCodeGroup/project-template/issues/778)).
