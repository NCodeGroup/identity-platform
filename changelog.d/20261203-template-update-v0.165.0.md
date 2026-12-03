### Changed

- `agents`: The project template moves from v0.162.0 to v0.165.0. Each plan writes its changelog entries to a file of
  its own in `changelog.d/`, and a release folds them into `CHANGELOG.md` with `./.template/Publish-Release.ps1 -Fold`
  after it tags `main`, so plans that run at the same time don't conflict on the changelog; the README's Releasing
  section, `CONTRIBUTING.md` and `GOVERNANCE.md` say so (project-template
  [ADR-0081](docs/decisions/project-template/0081-changelog-entries-are-a-file-per-plan-and-the-merge-settles-the-version.md)).
  `/ship-plan` renumbers a template decision record another plan took first; `codeql` skips its jobs in a merge
  queue, where the `push` run analyzes the same merge commit
  ([ADR-0084](docs/decisions/project-template/0084-a-merge-queues-codeql-run-analyzes-nothing.md)); `tag-release`
  fails, naming the exit code, when it can't find the commit to tag; and `AGENTS.md`'s Landing section counts a
  `push` workflow with no run on a merge commit two hours after it landed as a failed run (ADR-0080). The template's
  image, chart and Scorecard records, ADR-0082, ADR-0083, ADR-0085 and ADR-0086, arrive while this repository builds
  neither an image nor a chart
  ([NCodeGroup/project-template#744](https://github.com/NCodeGroup/project-template/issues/744),
  [#764](https://github.com/NCodeGroup/project-template/issues/764),
  [#761](https://github.com/NCodeGroup/project-template/issues/761),
  [#746](https://github.com/NCodeGroup/project-template/issues/746)).
