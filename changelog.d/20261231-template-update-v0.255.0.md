### Added

- `agents`: `.template/check-instructions.mjs`, which CI's `Markdown checks` job runs, fails when an instruction file
  passes 65,000 characters or the instruction files an agent loads pass 160,000 (project-template
  [ADR-0976](docs/decisions/project-template/0976-an-instruction-file-loads-with-the-files-its-rules-govern-within-a-size-limit.md)).
- `agents`: `.githooks/commit-msg` refuses a commit whose first line isn't Conventional Commits where
  `core.hooksPath` is `.githooks` (project-template
  [ADR-0978](docs/decisions/project-template/0978-commit-subjects-and-pull-request-titles-follow-conventional-commits.md)).

### Changed

- `agents`: The project template moves from v0.252.0 to v0.255.0. The planning, review, ship, run and feedback
  commands change as the template's release notes list, and the template's decision records ADR-0971 and ADR-0973 to
  ADR-0978 come with the update, under `docs/decisions/project-template/`.
- `docs`: `CONTRIBUTING.md` says commits and pull request titles follow Conventional Commits.
