# Architecture

How identity-platform is built. [assurance-case.md](assurance-case.md) explains why the design meets its security
requirements.

## Components

The [README](../README.md#layout) describes the layout: the reusable OpenTofu components under `modules/`, one concern
each and tested with mocked providers, and the live roots under `live/` that compose them for the platform's own
environments. Its [Components](../README.md#components) and [Live roots](../README.md#live-roots) tables name each
one, and each documents itself in its own `README.md`.

## Design Rules

- The platform's decisions are ADRs in the library repository's
  [`docs/decisions/`](https://github.com/NCodeGroup/identity/tree/main/docs/decisions); this repository holds only the
  project template's, in [decisions/project-template/](decisions/project-template/README.md).
- A live root uses a component only through a released version, never a branch or a local path.

## Build and Release

The `validate` workflow (`.github/workflows/validate.yml`) runs the local checks on every pull request and in the
merge queue, and `deploy` (`.github/workflows/deploy.yml`) plans each CI root on pull requests and applies the
reviewed plan after merge, once the `production` environment is approved. `AGENTS.md`'s Landing section sets
`release: none`: a maintainer tags the components by hand, as the README's [Releasing](../README.md#releasing)
section says.
