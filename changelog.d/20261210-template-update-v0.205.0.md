### Changed

- `agents`: The project template moves from v0.203.0 to v0.205.0. A Copilot session whose subagent tool can't start
  the repository's custom agents runs each stage of the coordinating commands on a general-purpose subagent;
  `/ship-plan` waits for a release workflow run still going on the merge commit before it tags or publishes;
  `/address-feedback` answers a review bot's finding that only asks a question with `Autopilot: not changed` and
  gives an item an earlier commit fixed the verdict `fix`; the planning commands bring a plan branch up to the
  default branch before they read code and before they write `PLAN.md`; `/plan-issue` checks whether an issue's
  work has already landed; `/run-issues` and `/ship-plan` merge in a head someone else pushed that adds nothing
  their branch lacks; `.template/check-markdown.mjs` skips a fenced block indented under a list item; and
  `.template/Test-MergeGate.ps1` reads a `required_checks` name with its comma written twice (project-template
  [NCodeGroup/project-template#1110](https://github.com/NCodeGroup/project-template/issues/1110),
  [#1077](https://github.com/NCodeGroup/project-template/issues/1077),
  [#1143](https://github.com/NCodeGroup/project-template/issues/1143),
  [#1114](https://github.com/NCodeGroup/project-template/issues/1114),
  [#1125](https://github.com/NCodeGroup/project-template/issues/1125),
  [#1091](https://github.com/NCodeGroup/project-template/issues/1091),
  [#1090](https://github.com/NCodeGroup/project-template/issues/1090),
  [#1105](https://github.com/NCodeGroup/project-template/issues/1105),
  [#1136](https://github.com/NCodeGroup/project-template/issues/1136)).
