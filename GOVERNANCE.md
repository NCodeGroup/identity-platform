# Governance

The NCode Group owns identity-platform. This page says who does what and how decisions are made.

## Roles

| Role | Who | Responsibilities |
| --- | --- | --- |
| Maintainer | @polewskm | Sets direction, triages issues, reviews and merges pull requests, answers vulnerability reports, applies `live/bootstrap` by hand and approves each `production` deployment, owns the repository's settings |
| Contributor | Anyone | Opens issues, and a pull request a maintainer asked for on its issue, under [CONTRIBUTING.md](CONTRIBUTING.md) and the [Code of Conduct](CODE_OF_CONDUCT.md) |
| Automation | `ncode-review[bot]`, `ncode-review-approver[bot]`, Dependabot, GitHub Actions | Reviews and approves a clean pull request, as `ncode-review-approver[bot]` where NCode Review's approver is set up, whose approval meets the ruleset's required approval ([project-template ADR-0036](docs/decisions/project-template/0036-a-required-approval-is-met-by-ncode-reviews-approver-app.md)), proposes dependency updates, runs CI, tags and publishes releases where `AGENTS.md`'s Landing section sets `release: tag+release`; never merges a pull request except the pin bump `code-review-auto-merge.yml` merges once the required checks pass and, where the ruleset requires an approval, it is approved: by `ncode-review-approver[bot]` after a clean review where NCode Review's approver is set up ([project-template ADR-0041](docs/decisions/project-template/0041-ncode-review-reviews-and-approves-dependabots-pull-requests.md)), else by a maintainer |

Only a maintainer has write access. A contributor who keeps contributing reviewed, merged work can be invited to become
a maintainer; the existing maintainers decide, and the change is recorded in this file.

Everyone with write access submits only work they have the right to submit.

## Decisions

- Day-to-day decisions are made in issues and pull requests. Anyone can comment; a maintainer decides.
- A decision someone would otherwise re-argue is recorded as an architecture decision record in the library
  repository's [`docs/decisions/`](https://github.com/NCodeGroup/identity/tree/main/docs/decisions), before or with
  the pull request that builds it: this repository records none of its own
  ([ADR-1502](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1502-code-a-self-hoster-could-use-is-public-and-identity-holds-the-products-and-platforms-decisions.md)).
  A change consumers can observe, such as a component's inputs or outputs or a live root's resources, starts as an
  issue in [NCodeGroup/identity](https://github.com/NCodeGroup/identity/issues).
- Where maintainers disagree, they discuss it on the issue; with no agreement, the change doesn't happen.

## Releases

Versions follow Semantic Versioning. `AGENTS.md`'s Landing section sets `release: none`: a maintainer tags the
components by hand and publishes the release with the notes `./.template/Publish-Release.ps1 -Notes` writes, and a
pull request then folds the version's changelog entries into its section of the changelog, as the README's
[Releasing](README.md#releasing) section says. A release tag is permanent.

## Continuity

The repository, its issues, decision records, build, release automation and documentation are all in the GitHub
organization that owns it, so anyone given access can carry on with no knowledge held elsewhere. The organization's
owners can administer every repository it holds, so they can step in when the repository's maintainers can't.

Owners today: @polewskm, the `NCodeGroup` organization's one owner. Continuity needs at least two people who can
administer the repository; until there are two, it is incomplete, and the OpenSSF Best Practices silver level can't be
claimed ([docs/best-practices-badge.md](docs/best-practices-badge.md)). The owner alone also applies
[`live/bootstrap`](live/bootstrap) and holds the passphrase that encrypts its state (`live/bootstrap/variables.tf`),
so a second owner needs that access too.

## Changing This Document

Governance changes through a pull request to this file, which a maintainer merges.
