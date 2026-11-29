# Documentation

The documents that describe identity-platform. Every document in `docs/` has a line here.

## What Lives Where

- [architecture.md](architecture.md) and [assurance-case.md](assurance-case.md): the components and the rules the design
  keeps, and why the design meets its security requirements.
- [best-practices-badge.md](best-practices-badge.md): where the repository meets each OpenSSF Best Practices criterion,
  for registering at bestpractices.dev.
- [best-practices-criteria.md](best-practices-criteria.md): every OpenSSF Best Practices criterion of the three levels,
  with the answer to expect, its evidence and the prompt that registers the project; the template owns it.
- [decisions/](decisions/README.md): the project template's decision records, in
  [decisions/project-template/](decisions/project-template/README.md). The platform's own decisions are ADRs in the
  library repository's [`docs/decisions/`](https://github.com/NCodeGroup/identity/tree/main/docs/decisions).
- Each component and live root documents itself in its `README.md`, under `modules/` and `live/`; the
  [README](../README.md) describes the layout, the conventions and how releases work.
- The platform's designs and runbooks, such as the
  [platform bootstrap runbook](https://github.com/NCodeGroup/identity/blob/main/docs/platform-bootstrap.md), live in
  the library repository's `docs/`.
- [replies.md](replies.md): the standard replies to people outside the project, for declining an issue, closing a pull
  request and answering a claim, which the maintainers post word for word.

## Rules

- A document changes in the same pull request as the code it describes. A pull request that changes a documented
  behavior, contract or procedure and leaves its document unchanged is incomplete.
- A document claims only what is built. Planned work is named with the library issue that tracks it, never
  described as if it existed.
- A document links to a decision record rather than restating its reasoning, so the reasoning has one home.
- A new document gets a line in this index, in the same change.
