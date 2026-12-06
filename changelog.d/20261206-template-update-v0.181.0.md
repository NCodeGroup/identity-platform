### Changed

- `agents`: The project template moves from v0.175.0 to v0.181.0. A template update's plan writes its changelog
  entries right before its gate, which stays the last step, and a step that changes no file, such as a check step or
  the gate, has the Files line `- Files: none`, for which `/orchestrate-plan` makes no commit; every `gh api` path
  that holds `{owner}` and `{repo}` is quoted for PowerShell; `/run-issues`, `/run-issues-all-in` and `/run-feedback`
  recommend no merge until every check run on the pull request's head has completed and none failed; `/triage-issues`
  judges an issue whose change already landed `done`; a `/run-issues-all-in` filter run takes the maintainer's word in
  the session as authorizing protected paths; and `/plan-feature`, `/plan-issue` and `/decompose-issue` name the web
  frontend stack, TypeScript, React and MUI built with Vite, and Astro Starlight for a documentation site
  (project-template
  [ADR-0094](docs/decisions/project-template/0094-a-maintainers-word-in-the-session-authorizes-protected-paths-in-a-filter-run.md),
  [ADR-0095](docs/decisions/project-template/0095-a-web-frontend-uses-typescript-react-and-mui-and-a-documentation-site-uses-starlight.md);
  [NCodeGroup/project-template#821](https://github.com/NCodeGroup/project-template/issues/821),
  [#822](https://github.com/NCodeGroup/project-template/issues/822),
  [#834](https://github.com/NCodeGroup/project-template/issues/834),
  [#840](https://github.com/NCodeGroup/project-template/issues/840),
  [#846](https://github.com/NCodeGroup/project-template/issues/846),
  [#847](https://github.com/NCodeGroup/project-template/issues/847),
  [#862](https://github.com/NCodeGroup/project-template/issues/862)).
- `docs`: `CONTRIBUTING.md` and `README.md` name PowerShell 7.6 or later wherever they name PowerShell
  ([NCodeGroup/project-template#818](https://github.com/NCodeGroup/project-template/issues/818)).
