# identity-platform

Infrastructure as code for the hosted [NCode.Identity](https://github.com/NCodeGroup/Identity) platform at
`ncodeid.net`: reusable OpenTofu components and the live configuration of the platform's own environments.

The repository is public on purpose: the platform's security must not depend on hiding how it is built. It never holds
credentials, state, plans, or backups — CI authenticates with short-lived OIDC tokens and reads vendor tokens from
encrypted SSM parameters
([ADR-1132](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1132-platform-infrastructure-code-is-public-on-github-and-its-state-and-backups-live-in-aws.md)).
Report vulnerabilities privately as described in [SECURITY.md](SECURITY.md); [CONTRIBUTING.md](CONTRIBUTING.md) says
how to propose a change.

Issues and discussion are welcome, and code is by invitation while the design settles, as
[CONTRIBUTING.md](CONTRIBUTING.md) says.

## Layout

| Path          | Holds                                                                                              |
| ------------- | -------------------------------------------------------------------------------------------------- |
| `modules/`    | Components: one concern each, no platform-specific defaults, tested with mocked providers          |
| `kubernetes/` | `components/<name>/`: in-cluster components Flux reconciles, one Kustomize directory each          |
| `live/`       | Roots for the platform's own environments; [`live/bootstrap`](live/bootstrap) is the root of trust |

Stacks and Flux cluster configuration (`stacks/`, `clusters/`) follow as the platform grows
([ADR-1133](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1133-the-hosted-platform-runs-only-the-published-artifacts-it-offers-self-hosters.md)).

### Components

| Component                                                    | Purpose                                                                         |
| ------------------------------------------------------------ | ------------------------------------------------------------------------------- |
| [`tags`](modules/tags)                                       | The shared tags, rendered for each vendor                                       |
| [`aws-state-backend`](modules/aws-state-backend)             | S3 bucket and KMS key for OpenTofu state                                        |
| [`aws-backup-bucket`](modules/aws-backup-bucket)             | Object Lock bucket that keeps each database backup for 14 days                  |
| [`aws-kms-key`](modules/aws-kms-key)                         | Customer-managed KMS key                                                        |
| [`aws-github-oidc`](modules/aws-github-oidc)                 | IAM roles GitHub Actions assumes through OIDC                                   |
| [`aws-kms-roles-anywhere`](modules/aws-kms-roles-anywhere)   | IAM Roles Anywhere access to one KMS key for a workload outside AWS             |
| [`aws-roles-anywhere-role`](modules/aws-roles-anywhere-role) | IAM Roles Anywhere identity with any policy for a workload outside AWS          |
| [`aws-ssm-secrets`](modules/aws-ssm-secrets)                 | A cell's Parameter Store prefix, KMS key and reader role, and generated secrets |
| [`cloudflare-zone`](modules/cloudflare-zone)                 | DNS zone with DNSSEC, CAA, DMARC, no-mail records, and redirects                |
| [`github-repository`](modules/github-repository)             | Hardened repository: rulesets, code scanning, Actions policy, environments      |
| [`oci-oke`](modules/oci-oke)                                 | OKE Basic cluster with a private API endpoint, a bastion and its node pool      |
| [`flux-bootstrap`](modules/flux-bootstrap)                   | Flux Operator and one FluxInstance that syncs a release tag                     |

In-cluster components, which Flux reconciles:

| Component                                                    | Purpose                                                            |
| ------------------------------------------------------------ | ------------------------------------------------------------------ |
| [`external-secrets`](kubernetes/components/external-secrets) | External Secrets Operator, reaching AWS through IAM Roles Anywhere |

### Live roots

| Root                               | Applied by                               | Manages                                                     |
| ---------------------------------- | ---------------------------------------- | ----------------------------------------------------------- |
| [`live/bootstrap`](live/bootstrap) | the owner, by hand                       | State, backups, CI roles and tokens, zone, repository rules |
| [`live/global`](live/global)       | CI, through the `production` environment | Inbound email; later, records for each environment          |

The [`deploy`](.github/workflows/deploy.yml) workflow plans every CI root on pull requests, applies the reviewed plan
after a merge to `main` (production applies wait for approval), and runs a daily drift check. CI authenticates to AWS
through GitHub OIDC with run-named sessions and reads vendor tokens from SSM — there are no stored secrets.

## Environments

The platform has exactly these environments: **`production`** (every customer tenant), **`lab`** (the owner's private
proving ground), and ephemeral **`ci`** runs; cross-environment foundations are **`shared`**. A customer's dev, test,
and staging are tenants on production — those words never name a platform environment
([ADR-1495](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1495-the-hosted-platform-runs-customer-environments-as-tenants-on-production-under-the-ncodeid-net-platform-domain.md)).

## Conventions

- **Deletion protection.** Every stateful component takes `deletion_protection` (default `true`). It drives the
  provider's own safeguards (no force-destroy, archive instead of delete) and a `terraform_data.deletion_guard` whose
  `prevent_destroy` makes any plan that would destroy the component fail. The lab sets it to `false`; production and
  shared foundations keep `true`.
- **Tags.** Every resource carries the same `snake_case` tags — `application`, `environment`, `owner_email`, `account`,
  `managed_by`, `source`, plus the component's `component`, `role`, `data_classification`, and `deletion_protection`.
  Values are static so plans never drift
  ([ADR-1135](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1135-platform-resources-carry-one-stable-tag-set-and-provenance-comes-from-attestations-and-audit-logs.md)).
- **Versions.** The OpenTofu version is pinned in `.opentofu-version`, terraform-docs' in `.terraform-docs-version` and
  Trivy's in `.trivy-version`; CI and the dev container install those versions, and the weekly
  [`tool-pins`](.github/workflows/tool-pins.yml) workflow reports each of these pins, and the dev container's own, that
  falls behind an upstream release at least seven days old, as it does the `mirror-images` workflow's cosign, Grype and
  crane pins. Components declare provider version ranges whose floor is the first release with every resource and
  attribute they use (check the provider's tagged sources, not just the current docs); each live root pins exact
  providers in its committed `.terraform.lock.hcl`.
- **Images.** Every third-party image a cluster runs comes from the platform's mirror,
  `ghcr.io/ncodegroup/mirror/<registry>/<repository>`, pinned by its publisher's digest, so each cluster's admission
  policy admits it
  ([ADR-1569](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1569-each-cluster-admits-only-signed-images-from-the-platforms-registry.md)).
  [`.github/mirror-images.json`](.github/mirror-images.json) lists each image with its tag, its digest, its publisher's
  signer and the fixed vulnerabilities a review accepted in it; Renovate proposes each new tag and digest, and the
  [`mirror-images`](.github/workflows/mirror-images.yml) workflow verifies and scans each one on every pull request that
  changes the list, and copies and signs it from `main`. Its `copy` job runs unattended, in no protected environment:
  its gate is the pull request that changes the list, which `main`'s ruleset requires and on which the `check` jobs
  verify and scan each image, since a required reviewer would hold every run on `main`, which an agent's landing waits
  for. A component that adds an image adds it to the list in the same pull request:
  `build/tests/mirror-images.tests.ps1` fails while a Kubernetes component names an image the list
  doesn't hold. Renovate changes only the list, so each of its pull requests that moves an image a component pins says
  in its notes which pins to move with it by hand: `external-secrets`' image tags, with its chart's digest for a new
  controller, and `flux-bootstrap`'s `operator_version`, with the Flux controllers its manifests name. No custom manager
  moves them, since the controller's image moves with its chart, and Flux's controllers with the operator's manifests,
  which Renovate doesn't read.
- **Releases.** The repository releases with one semantic version; release tags are immutable. Live roots consume
  components only by released version — `git::https://github.com/NCodeGroup/identity-platform.git//modules/<name>?ref=vX.Y.Z`
  — and CI rejects local paths there (the member rule,
  [ADR-1133](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1133-the-hosted-platform-runs-only-the-published-artifacts-it-offers-self-hosters.md)).
  The steps are in [Releasing](#releasing).
- **Documentation.** Each component and root has a README; the section between `BEGIN_TF_DOCS` and `END_TF_DOCS` is
  generated by terraform-docs and checked in CI.

## Working locally

A GitHub Codespace, or VS Code with the Dev Containers extension, opens the repository in a dev container that
[.devcontainer/devcontainer.json](.devcontainer/devcontainer.json) sets up with Git, PowerShell 7.6 or later and the
tools below: [build/Install-Tools.ps1](build/Install-Tools.ps1) installs tenv with the OpenTofu version in
`.opentofu-version`, terraform-docs, gitleaks, Trivy and pre-commit when the container is created, checks each download
against the SHA-256 its release publishes, and runs `pre-commit install` unless `core.hooksPath` is set, so the
commands below run as they are. The [`devcontainer`](.github/workflows/devcontainer.yml) workflow builds it on each
pull request that changes it, and runs the tools and the pre-commit hooks in it.

Elsewhere, install the tools — on Windows with winget and [uv](https://docs.astral.sh/uv/):

```powershell
winget install --exact Tofuutils.Tenv Terraform-docs.Terraform-docs Gitleaks.Gitleaks AquaSecurity.Trivy astral-sh.uv
uv tool install pre-commit --python 3.14   # uv-managed Python: PyYAML ships no Python 3.15 wheels, so 3.15 needs a C compiler
uv tool update-shell                        # puts uv's tool directory on PATH
```

On macOS: `brew install tenv terraform-docs gitleaks trivy pre-commit`.

PowerShell 7.6 or later (`pwsh`) is also required for the agent-customization checks, the warning gate and the
workflow commands under `.claude/` and `.github/`. The GitHub-hosted Ubuntu runner already provides it.

The installers change the user `PATH`, which running shells don't see — and VS Code terminals inherit it from VS Code,
so they don't see it until VS Code restarts. Reload it in the current PowerShell session instead:

```powershell
$env:PATH = [Environment]::GetEnvironmentVariable('Path', 'User') + ';' + [Environment]::GetEnvironmentVariable('Path', 'Machine')
```

Then, in the repository (the dev container has run `tenv tofu install`, and `pre-commit install` unless
`core.hooksPath` is set):

```powershell
tenv tofu install      # the version in .opentofu-version, signature-verified
pre-commit install     # gitleaks, tofu fmt, and terraform-docs on every commit
```

Check a component or root the way CI does:

```powershell
pwsh -NoProfile -File .\build\tests\agent-customizations.tests.ps1
pwsh -NoProfile -File .\build\tests\tofu-strict.tests.ps1
pwsh -NoProfile -File .\build\tests\install-tools.tests.ps1
pwsh -NoProfile -File .\build\tests\tool-pins.tests.ps1
pwsh -NoProfile -File .\build\tests\mirror-images.tests.ps1

tofu fmt -check -recursive
.\build\tofu-strict.ps1 -chdir=modules/tags init -backend=false
.\build\tofu-strict.ps1 -chdir=modules/tags validate
.\build\tofu-strict.ps1 -chdir=modules/tags test
```

`.\build\tofu-strict.ps1` runs tofu and fails on a warning, as `validate` does, because OpenTofu exits 0 on one.

Scan the configuration as the `Configuration scan` check does, and build each in-cluster component as `validate` does:

```powershell
trivy config --skip-check-update --tf-exclude-downloaded-modules --misconfig-scanners terraform,kubernetes --exit-code 1 .
kubectl kustomize kubernetes/components/external-secrets
```

Every finding fails the scan, whatever its severity. Accept one only with a `#trivy:ignore:<ID>` line right above the
resource, below a comment that says why.

Regenerate the docs after changing variables or outputs:

```powershell
terraform-docs --config .terraform-docs.yml --recursive --recursive-path modules --recursive-include-main=false .
terraform-docs --config .terraform-docs.yml --recursive --recursive-path live --recursive-include-main=false .
```

After changing a live root's providers, record checksums for every platform CI and contributors use:

```powershell
tofu -chdir=live/<root> providers lock -platform=linux_amd64 -platform=linux_arm64 -platform=windows_amd64 -platform=darwin_arm64
```

The [`validate`](.github/workflows/validate.yml) workflow runs all of this on every pull request and in the
merge queue, and is required to merge into `main`.

Two `tofu test` limits shape the tests:

- Mocked providers can't import, and an `import` block crashes `tofu test`. A root that adopts existing resources gates
  its imports behind a variable its tests set to `false` (`adopt_existing_repository` in `live/bootstrap`).
- A mocked attribute of nested type needs every one of its fields, or OpenTofu rejects the mock with
  "Invalid mock/override field".

## Releasing

A component change reaches a live root in two pull requests with a release between them: the change merges, `main` is
tagged, and a second pull request moves the live roots to the tag. Only a change to a component's `.tf` files needs a
release; everything else — docs, CI, the live roots, and a component's README or tests — ships with the next one.

1. **Merge the component change** in its own pull request: `feat(<component>): …` or `fix(<component>): …`, with `!`
   when it breaks consumers. Its plan writes the change's entries to a file of its own in `changelog.d/`, as
   [changelog.d/README.md](changelog.d/README.md) says.
2. **Choose the version** from what changed in the components' `.tf` files since the last tag — not from pull request
   titles. List it with `git log --oneline <last tag>..main -- 'modules/*.tf'`. The repository has one version for every
   component. Before 1.0, a breaking change bumps the minor version (`v0.3.0` → `v0.4.0`) and anything else bumps the
   patch (`v0.3.1`).
   Breaking means a consumer must act to adopt the release: a removed or reshaped input or output, a new required
   input, a forced resource replacement, a raised provider or OpenTofu floor, or a new permission for the credentials
   that apply it.
3. **Tag `main`.** The `release-tags` ruleset protects `v*` tags from deletion and from being moved, so a pushed tag is
   permanent — tag the merged commit, never a local one:

   ```powershell
   git switch main; git pull --ff-only
   git tag -a v0.4.0 -m "v0.4.0"
   git push origin v0.4.0
   ```

4. **Publish the release** on GitHub from the tag: write its notes with
   `./.template/Publish-Release.ps1 -Notes vX.Y.Z -OutFile <file>`, which takes the entries of each `changelog.d/`
   file the tag added and each line `## [Unreleased]` gained since the last tag, in their groups, then publish them
   with `gh release create vX.Y.Z --verify-tag --title vX.Y.Z --notes-file <file>`. Each bullet starts with the
   component in backticks, a breaking one with `**Breaking:**`, and says what the consumer must do — a token
   permission, a provider floor, an input that changed shape.
5. **Fold the changelog** in a pull request titled `docs(changelog): release vX.Y.Z`: run
   `./.template/Publish-Release.ps1 -Fold`, which adds `## [X.Y.Z] - <date>` to [CHANGELOG.md](CHANGELOG.md), dated
   by the tagged commit, with the release's entries in their groups, adds the version's link line, points the
   `[unreleased]` link at `compare/vX.Y.Z...HEAD`, and deletes the files and lines it took in. Since `release: none`
   makes no release when a pull request merges, `-Fold` also moves each `changelog.d/` file no release published
   into `## [Unreleased]`, which a template update's plan does between releases (project-template
   [ADR-0087](docs/decisions/project-template/0087-notes-come-from-publish-release-and-release-none-folds-every-entry-file.md)).
   `-WhatIf` lists them and changes nothing.
6. **Adopt the release** in each live root that uses components, in a pull request titled
   `chore(<root>): consume vX.Y.Z`:
   - Move every `?ref=` in the root to the new tag — unchanged components too, so a root runs a single release.
   - Regenerate the root's docs with the `terraform-docs` command above.
   - Run `init -backend=false -lockfile=readonly`, `validate`, and `test` on the root. If the release raises a provider
     floor above the root's `.terraform.lock.hcl`, the read-only init fails: run `init -backend=false -upgrade`, then
     the `providers lock` command above, and commit the lock file.
   - In the description, carry over the release's consumer actions and state the expected plan.

   Dependabot's weekly `opentofu` run proposes the same bumps a week after a release, one component at a time and
   without the docs. Adopt by hand instead; Dependabot closes its pull requests once the root already uses the release.

7. **Apply.** After the adoption merges, `deploy` applies a CI root once the `production` environment is approved;
   [`live/bootstrap`](live/bootstrap#later-runs) is applied by hand.

## Working with agents

Coding agents start from [AGENTS.md](AGENTS.md), which lists the instruction files they load. The plan-and-execute
workflow files come from the [project template](https://github.com/NCodeGroup/project-template), and
`.\.template\Update-Project.ps1` updates them; `/plan-template-update` plans that update from a trial run first. The
weekly `template-update` workflow opens an issue labeled `template-update` when a newer template version is out, and
closes it once the repository has updated.
Multi-step changes run as plan-and-execute: Claude Opus plans into `PLAN.md`, Claude Sonnet 5.5 executes it one
verified step at a time, and Opus re-plans any step that comes back
([ADR-1170](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1170-agent-work-is-planned-on-claude-opus-and-executed-step-by-step-on-claude-sonnet.md)).
Agents validate locally only; they never plan or apply against live state.

Both VS Code **Local** prompts and **Copilot** skills are supported intentionally. The `validate` workflow checks that
the two formats stay synchronized. Copilot skills use the model selected for the session; select the planning or review
model yourself. Do not bulk-convert the repository prompts in the migration UI: their skills already exist. See
[Local and Copilot customizations](AGENTS.md#local-and-copilot-customizations) for model selection, validation, and
migration-banner guidance.

## Building the platform from zero

Follow the [platform bootstrap runbook](https://github.com/NCodeGroup/Identity/blob/main/docs/platform-bootstrap.md):
the vendor sign-ups and other one-time manual steps, then [`live/bootstrap`](live/bootstrap), after which everything
runs from GitHub Actions.

## License

[Apache-2.0](LICENSE).
