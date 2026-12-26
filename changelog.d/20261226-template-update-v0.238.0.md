### Added

- `ci`: `.github/workflows/code-review-pin.yml` comes with the update. Its `Code review pin` job loads the NCode Review release that `code-review.yml` pins, before a pull request that moves the pin merges, so a release whose action file doesn't load can't merge itself (project-template [ADR-0944](docs/decisions/project-template/0944-a-pin-update-of-ncode-review-loads-the-release-before-it-merges.md)). The merge gate requires the job once the project template's `tools/Set-RepositoryBaseline.ps1 -Repo NCodeGroup/identity-platform` runs for this repository after this update merges.
- `agents`: A plan can hold its pull request for a person's check with a `- Hold:` line under its Decisions; no run lands such a pull request under `merge: auto` (project-template [ADR-0943](docs/decisions/project-template/0943-a-plan-can-hold-its-pull-request-for-a-persons-check.md)).

### Changed

- `agents`: The project template moves from v0.234.0 to v0.238.0. The plan format, `/ship-plan`, `/run-issues`, `/run-feedback`, `/review-plan-diff`, `/run-epic` and the other planning and review commands change as the template's release notes list. The template's decision records ADR-0927 to ADR-0946 come with the update, under `docs/decisions/project-template/`.

### Fixed

- `agents`: `.template/apply-plan-step.mjs` fails an edit whose verb is in lower case instead of skipping it, and `.template/check-default-branch.mjs` asks the remote for the default branch in a clone with no `origin/HEAD`.
