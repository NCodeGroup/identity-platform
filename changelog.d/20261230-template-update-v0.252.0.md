### Added

- `agents`: `.github/copilot/settings.json` sets `contextTier: long_context`, so a Copilot CLI session's instructions
  and tools fit its context budget (project-template
  [ADR-0972](docs/decisions/project-template/0972-a-repository-that-names-copilot-clis-model-names-its-context-tier-too.md)).
- `agents`: `.claude/rules/opentofu.md` has Claude Code read the OpenTofu conventions before it edits a `.tf` or
  `.tftest.hcl` file.

### Changed

- `agents`: The project template moves from v0.245.0 to v0.252.0. The planning, review, ship, run and feedback commands
  change as the template's release notes list, and the template's decision records ADR-0958 to ADR-0970 and ADR-0972
  come with the update, under `docs/decisions/project-template/`.
- `agents`: Each agent tool loads each instruction file once. `CLAUDE.md` and `AGENTS.md` import nothing: Claude Code
  reads `AGENTS.md` and the instruction files through `.claude/rules/`, and Copilot loads the instruction files by
  their `applyTo` (project-template
  [ADR-0970](docs/decisions/project-template/0970-each-agent-tool-loads-each-instruction-file-once.md)).
- `ci`: `tag-release` queues every run instead of dropping a waiting one (project-template
  [ADR-0962](docs/decisions/project-template/0962-the-tag-workflow-queues-every-push-run.md)).
