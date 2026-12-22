### Changed

- `agents`: The project template moves from v0.227.0 to v0.234.0. A pull request's description names each issue
  its plan leaves open under `Issues this plan leaves open:`; `/plan-issue`'s and `/plan-bugfix`'s Copilot skills
  read their steps from more parts; the plan format, `/replan-step`, `/review-plan-diff`, `/ship-plan`,
  `/run-issues`, `/run-feedback`, `/address-feedback`, `/continue-plan`, `/run-epic` and `/triage-issues` change
  as the template's release notes list; and the template's decision records ADR-0925 and ADR-0926 come with the
  update (project-template
  [ADR-0925](docs/decisions/project-template/0925-an-outside-plans-target-is-the-repository-that-holds-the-storys-files.md),
  [ADR-0926](docs/decisions/project-template/0926-the-baseline-turns-off-approval-settings-that-block-every-merge-in-a-ruleset-of-the-owners.md)).

### Fixed

- `agents`: `.template/Update-Project.ps1` reads a relative `-TemplateClone` and shows its help through `Get-Help`
  again; `.template/apply-plan-step.mjs` fails on an edit in a shape the plan format doesn't give instead of
  skipping it; `.template/check-markdown.mjs` passes a list item that links a decision record when its text goes
  on below it; and `.template/Publish-Release.ps1` reads the repository's address again after a read fails
  without a 4xx status.
