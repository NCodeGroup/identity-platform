### Changed

- `agents`: The project template moves from v0.191.0 to v0.203.0. A plan records an open issue it completes that isn't
  a follow-up in a `Completes #<number>` decision, and lists work only a CI run can do under its
  `## After the first CI run` section; `/run-issues` and `/run-feedback` re-run each failed check once before judging
  it, ask NCode Review for a review after declining or answering a `blocker` or `should-fix` finding, and post a
  round's `/review` request after its replies; a step still open when a plan's pull request merges becomes a follow-up
  that `/ship-plan` files; a `protected:yes` word authorizes protected paths from the start of a `/run-issues-all-in`
  or `/run-epic` run; `/ship-plan` names each re-planned step on a `Re-planned steps:` line of the pull request
  description; `.template/Test-MergeGate.ps1` counts a merge queue that merges one pull request at a time in place of
  the up-to-date requirement; and `.template/find-merge-hotspots.mjs` lists the files that merges change and conflict
  in most (project-template
  [ADR-0900](docs/decisions/project-template/0900-the-templates-every-project-records-continue-from-0900.md),
  [ADR-0901](docs/decisions/project-template/0901-a-protected-yes-word-in-the-request-authorizes-protected-paths-from-the-start.md),
  [ADR-0902](docs/decisions/project-template/0902-the-shipped-commands-improve-through-measured-changes-to-their-text.md),
  [ADR-0903](docs/decisions/project-template/0903-a-repositorys-answers-record-every-setting-the-baseline-takes-for-it.md),
  [ADR-0904](docs/decisions/project-template/0904-a-public-repository-merges-through-a-merge-queue-and-a-high-churn-file-takes-the-paved-path.md);
  [NCodeGroup/project-template#995](https://github.com/NCodeGroup/project-template/issues/995),
  [#1013](https://github.com/NCodeGroup/project-template/issues/1013),
  [#1015](https://github.com/NCodeGroup/project-template/issues/1015),
  [#1017](https://github.com/NCodeGroup/project-template/issues/1017),
  [#1019](https://github.com/NCodeGroup/project-template/issues/1019),
  [#1051](https://github.com/NCodeGroup/project-template/issues/1051),
  [#1056](https://github.com/NCodeGroup/project-template/issues/1056),
  [#1081](https://github.com/NCodeGroup/project-template/issues/1081)).
