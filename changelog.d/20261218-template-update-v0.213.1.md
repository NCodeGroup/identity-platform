### Added

- `agents`: An issue whose work waits on an event no GitHub issue tracks opens with a `Waits on` callout, and an issue
  whose own text makes its work wait on an event that hasn't happened isn't ready to plan; `/triage-issues`,
  `/plan-issue`, `/decompose-issue` and `/run-issues-all-in` read it (project-template
  [ADR-0914](docs/decisions/project-template/0914-an-issue-that-waits-on-an-event-no-issue-tracks-opens-with-a-waits-on-callout.md)).

### Changed

- `agents`: The project template moves from v0.212.0 to v0.213.1. The plan format, `/replan-step`,
  `/review-plan-diff`, `/plan-issue`, `/ship-plan`, `/run-issues`, `/run-feedback`, `/run-epic`, `/address-feedback`
  and `/triage-issues` change as the template's release notes list for v0.213.0; `/run-feedback` resolves a landing
  pull request's threads and turns auto-merge off and on once for one the merge queue never took; and the template's
  decision records ADR-0913 to ADR-0919 come with the update.
- `ci`: `code-review` checks out the default branch with its tags, so a review can read a release's tree.

### Fixed

- `agents`: `.template/Publish-Release.ps1` starts the publishing workflow on a re-run after its dispatch failed
  ([NCodeGroup/project-template#1402](https://github.com/NCodeGroup/project-template/issues/1402)).
