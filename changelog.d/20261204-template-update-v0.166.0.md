### Changed

- `agents`: The project template moves from v0.165.0 to v0.166.0. A release made by hand publishes the notes
  `./.template/Publish-Release.ps1 -Notes` writes, and `-Fold` also moves each `changelog.d/` entry file no release
  published into `CHANGELOG.md`'s `## [Unreleased]`, so the changelog stays current between releases; the README's
  Releasing section, `AGENTS.md`, `CONTRIBUTING.md` and `GOVERNANCE.md` say so (project-template
  [ADR-0087](docs/decisions/project-template/0087-notes-come-from-publish-release-and-release-none-folds-every-entry-file.md)).
  The comments above the visibility step in `scorecard`, `dependency-review` and `tag-release` name the template's
  `codeql.yml`
  ([NCodeGroup/project-template#771](https://github.com/NCodeGroup/project-template/issues/771),
  [#772](https://github.com/NCodeGroup/project-template/issues/772),
  [#773](https://github.com/NCodeGroup/project-template/issues/773),
  [#774](https://github.com/NCodeGroup/project-template/issues/774)).
