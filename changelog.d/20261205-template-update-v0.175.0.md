### Changed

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
