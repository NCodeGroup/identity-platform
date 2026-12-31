# Assurance Case

This page states identity-platform's security requirements, the threats it considers, and why the design and the way it
is built meet them. [architecture.md](architecture.md) describes the components; [README.md](../README.md) is the
user-facing summary.

## Security Requirements

The requirements follow the guardrails of
[ADR-1132](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1132-platform-infrastructure-code-is-public-on-github-and-its-state-and-backups-live-in-aws.md):
the repository is public on purpose, so the platform's security must not depend on hiding how it is built.

- **R1.** The repository holds no credential, state, plan or backup. GitHub secret scanning with push protection is on
  (`modules/github-repository`), and the `gitleaks` pre-commit hook checks each commit. A value that is a secret or
  personal data is a `sensitive` variable that CI reads from SSM Parameter Store, such as `email_destination` in
  `live/global`, and the passphrase that encrypts `live/bootstrap`'s state is held by the owner, never by the
  repository or CI.
- **R2.** CI holds no long-lived cloud credential. A job exchanges its GitHub OIDC token for a one-hour session on an
  IAM role (`.github/actions/aws-oidc`), whose trust policy (`modules/aws-github-oidc`) accepts only the audience
  `sts.amazonaws.com`, exact subjects in GitHub's immutable form, which names the owner and the repository by their
  numeric IDs, never a wildcard, and a session named `gh-<run_id>-<run_attempt>`, so CloudTrail ties every call to its
  workflow run
  ([ADR-1135](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1135-platform-resources-carry-one-stable-tag-set-and-provenance-comes-from-attestations-and-audit-logs.md)).
  Vendor tokens are SSM `SecureString` parameters, encrypted with a customer-managed KMS key and read at run time, and
  the job masks each value it reads.
- **R3.** Each CI role holds only what its job needs (`live/bootstrap/ci_access.tf`). The `<name_prefix>-plan` role,
  which plans pull requests and checks `main` for drift, reads the CI roots' state, writes only their lock files and
  reads only `/<repository>/plan/*`, which holds the read-only Cloudflare token. `<name_prefix>-apply-lab`, trusted only
  from the `lab` environment, reads and writes only the lab's state and secrets. `<name_prefix>-apply-production`,
  trusted only from the `production` environment, writes only the `global` and `production` state and reads only their
  secrets. No CI role reaches `live/bootstrap`'s state. Each Cloudflare token is limited to the platform's zone and
  account, the plan's only reads, and each expires 30 days after the rotation that made it, which the bootstrap root
  repeats every 90 days by default (`live/bootstrap/cloudflare.tf`).
- **R4.** State and plans are encrypted twice. The state bucket (`modules/aws-state-backend`) is versioned and keeps
  each earlier version for 90 days, blocks public access, disables ACLs, refuses a request made without TLS, and
  encrypts with a customer-managed KMS key that rotates. On top of that, every root encrypts its state and its plans
  client-side with AES-GCM and `enforced = true`, so OpenTofu never writes either unencrypted: the CI roots with a key
  from that KMS key, so reading their state needs both S3 access and `kms:Decrypt`, and `live/bootstrap`, which creates
  the key, with the owner's passphrase of at least 32 characters. The plan `deploy` hands from its plan job to its apply
  job is that encrypted file, kept for one day.
- **R5.** A change reaches live infrastructure only from reviewed code on `main`. `deploy` applies only the plan it
  made for `main`, after a push or a run started by hand, in a job bound to the root's GitHub environment, which only
  `main` can deploy to; the `production` environment waits for its required reviewer, and no administrator can bypass
  it (`modules/github-repository`). The owner applies `live/bootstrap` by hand. A live root uses a component only at a
  released tag, which `validate` checks (the member rule,
  [ADR-1133](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1133-the-hosted-platform-runs-only-the-published-artifacts-it-offers-self-hosters.md))
  and the `release-tags` ruleset keeps from being moved or deleted, and each live root pins its providers' checksums
  in `.terraform.lock.hcl`, which `init -lockfile=readonly` holds it to.
- **R6.** Stateful resources resist deletion, and backups can't be deleted early. Every stateful component takes
  `deletion_protection`, `true` by default, which adds a `prevent_destroy` guard so a plan that destroys it fails, turns
  `force_destroy` off and archives a repository instead of deleting it; a KMS key waits the longest window, 30 days,
  before it is deleted. The backup bucket (`modules/aws-backup-bucket`) locks each object in Object Lock's compliance
  mode, so no credential can delete a backup before its retention ends; it uses S3-managed encryption, so a KMS key
  scheduled for deletion can't make locked backups unreadable; and it offers the backup job a write-only policy that
  can add objects but never read, list or delete one, or lengthen its retention. A lifecycle rule hides each backup
  behind a delete marker once its 14-day retention ends and deletes its version a day later, and the bucket keeps no
  other copy, so no backup outlives that bound by more than a day
  ([ADR-1557](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1557-the-hosted-platform-keeps-backups-for-at-most-14-days.md)).
- **R7.** The platform's zone is signed, and its mail is receive-only. `modules/cloudflare-zone` turns DNSSEC on,
  publishes CAA records that name only the configured certificate authorities, for wildcard names too, with an `iodef`
  address, turns Universal SSL off so Cloudflare adds no CAA records of its own, except on a zone that only redirects,
  whose CAA records then name Cloudflare's CAs too, and publishes DMARC `p=reject` with strict alignment for the apex
  and its subdomains. A zone that receives no mail publishes a null MX record and an SPF record that authorizes no
  sender. `live/global` forwards only the exact aliases it lists, without plus-addressing, and drops all other mail.
- **R8.** Workflows run with the least they need. The default workflow token only reads and can't approve a pull
  request; only selected actions run, each pinned by its full commit SHA, which the repository requires
  (`modules/github-repository`); every checkout keeps no credentials, except the one in `tag-release`'s tagging job,
  which pushes the tag and doesn't run while `release: none`; `deploy` gives no OIDC token to a fork's or
  Dependabot's pull request; and an outside contributor's pull request runs no workflow until a maintainer approves
  it.

Users must not rely on what these requirements don't say. As of 2026-11-29, `main`'s `default-branch` ruleset requires
the `validate` and `build-and-test` checks and CodeQL's code-scanning rule, but no approving review, so with one
maintainer a change merges on that maintainer's judgment and NCode Review's, not a second person's review; the
`production` environment's one required reviewer is that maintainer, who may approve their own deployment; and the
`lab` environment has no reviewer. `live/bootstrap` declares the `validate` and `Configuration scan` checks and no
code-scanning rule, so its next apply would drop `build-and-test` and the code-scanning rule until
[NCodeGroup/Identity#968](https://github.com/NCodeGroup/Identity/issues/968) lands. `deploy`'s plan is no required
check: it plans only a pull request that changes `live/` or its workflows, and a fork's or Dependabot's pull request
gets no cloud credentials to plan with, so the plan a reviewer reads is advisory, and the daily drift run and the
`production` approval guard what is applied.
No database runs yet, so no backup is written and no restore has been drilled. A workflow outside the protected
environments holds at most the plan role's read access, as ADR-1132 accepts, with one exception: `mirror-images`' `copy`
job runs on `main` in no environment with `packages: write` and `id-token: write`, so it can push to
`ghcr.io/ncodegroup/mirror/` and sign keyless under the identity each cluster's admission policy admits. It checks out
no code and copies only the digests that `.github/mirror-images.json`, reviewed in a pull request, lists, but a
compromised action or tool in that job could publish a signed image the clusters would admit.

## Threat Model

The trust boundary is the platform's control plane. Inside it are `main` and the workflows it holds, the platform's
AWS account, its Cloudflare account and the GitHub organization's settings, which the owner administers. What crosses
it: pull requests, untrusted until they merge; GitHub's OIDC tokens, which AWS STS exchanges for a role's session; the
vendor tokens a job reads from SSM; and the providers, actions and OpenTofu release CI runs, each pinned. Out of scope:
a compromise of GitHub, AWS or Cloudflare themselves, or of the owner's accounts, and a maintainer acting against the
platform ([SECURITY.md](../SECURITY.md)).

| Threat | In scope | Countered by |
| --- | --- | --- |
| A credential, state, plan or backup is committed or published | Yes | R1, and R4: the plan file leaves its job only encrypted, and the summary a plan job shows redacts every `sensitive` value |
| A fork's pull request runs with cloud credentials | Yes | R8: no OIDC token for a fork, and a maintainer approves an outside contributor's runs first; R2: each role trusts exact subjects of this repository alone |
| A leaked CI credential is reused later | Yes | R2: sessions last one hour; R3: Cloudflare tokens expire and rotate |
| A workflow or action outside the protected environments is compromised | Yes | R3 bounds it to the read-only plan role, as ADR-1132 accepts, except `mirror-images`' `copy` job on `main`, whose `packages: write` and `id-token: write` let it push to the mirror and sign an image the admission policy admits; R8 pins every action by commit SHA, and that job checks crane's archive against a pinned SHA-256; see [Security Reviews](#security-reviews) |
| A change reaches production without review | Yes | R5 |
| State or a plan is read from S3 or the artifact store | Yes | R4: it needs both access to the object and `kms:Decrypt` on the state key |
| State is lost, corrupted or rolled back | Yes | R4: versioning keeps 90 days of history; R6: the bucket can't be destroyed while protected |
| Backups are deleted or encrypted for ransom | Yes | R6: Object Lock in compliance mode and a write-only writer |
| A component changes under a live root, or a provider is swapped | Yes | R5: released, immutable tags and provider checksums |
| An upstream action, provider or tool is compromised | Partly | R5 and R8: every one is pinned, and Dependabot, or Renovate for the mirror's images, moves a pin only after a seven-day cooldown in a reviewed pull request; a pinned version that was already malicious isn't caught |
| The zone is hijacked, a certificate is mis-issued for it, or mail is spoofed from it | Yes | R7 |
| An apply destroys a stateful resource | Yes | R6's guards make that plan fail, and R5 holds a `production` apply until its reviewer approves the plan |
| A compromise of the lab reaches production | Yes | R3: the lab's role reaches only the lab's state and secrets |
| A maintainer merges or applies a harmful change | No | Out of scope: the checks, NCode Review and the `production` approval reduce the chance, and [GOVERNANCE.md](../GOVERNANCE.md) says who does what |

## Secure Design Principles Applied

- **Economy of mechanism:** one component per concern, one OIDC component that makes every CI role, one reusable
  workflow (`tofu-root.yml`) that plans and applies every CI root, and one `tags` component that renders the shared
  tags; the CI roots use only OpenTofu, the AWS CLI and GitHub Actions, with no deployment service of their own.
- **Fail-safe defaults:** `deletion_protection` is `true` unless a root turns it off; encryption is `enforced`, so an
  unencrypted write fails rather than falls back; the buckets refuse a request without TLS; a warning fails
  `validate` like an error; the daily drift check fails when `main` and the platform differ; and mail to an unknown
  address is dropped.
- **Complete mediation:** every AWS call runs in a session STS issued after checking the token's audience, subject and
  session name; every apply runs through its environment's branch rule and, for `production`, its reviewer; every
  state read needs both the S3 permission and the KMS key.
- **Least privilege:** R3 and R8. Each CI role reaches only its roots' state and its own secrets, the plan role writes
  nothing but lock files, the Cloudflare tokens are scoped by permission and by zone, and the backup writer can't read
  what it writes.
- **Separation of privilege:** planning and applying use different roles, a production apply needs the reviewer's
  approval as well as the merge, and `live/bootstrap`, which creates every CI role and key, is outside CI and encrypted
  with a passphrase CI never holds.
- **Open design:** the code, the workflows, the tests and the decisions are public, and nothing depends on hiding how
  the platform is built
  ([ADR-1132](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1132-platform-infrastructure-code-is-public-on-github-and-its-state-and-backups-live-in-aws.md));
  only credentials, state, plans, backups and personal data are kept out of the repository.

## Common Weaknesses Countered

- CWE-798, use of hard-coded credentials: R1 and R2.
- CWE-522, insufficiently protected credentials: R2's KMS-encrypted SSM parameters and short sessions, and R3's
  expiring, rotated vendor tokens.
- CWE-312, cleartext storage of sensitive information: R4.
- CWE-319, cleartext transmission of sensitive information: R4's TLS-only bucket policy, which the backup bucket has
  too.
- CWE-532, insertion of sensitive information into a log file: R1's `sensitive` values, which a rendered plan
  redacts, and R2's masking of every value a job reads.
- CWE-250, execution with unnecessary privileges: R3 and R8.
- CWE-284, improper access control: R5's environments, branch rules and reviewer, and R6's Object Lock.
- CWE-494, download of code without an integrity check: R5's provider checksums, R8's SHA-pinned actions, the
  checksum `validate` verifies before it runs terraform-docs, the checksums `build/Install-Tools.ps1` verifies
  before it installs the dev container's tools, the SHA-256 that `mirror-images` pins for Grype's and crane's
  release archives, and its check of each third-party image's publisher signature, keyless, where the list names
  the signer.
- CWE-829, inclusion of functionality from an untrusted control sphere: R5's member rule and immutable tags, and R8.
- CWE-1395, dependency on a vulnerable third-party component: Dependabot's version and security updates for the
  actions, the providers and the pre-commit hooks, and, for each third-party image a cluster runs, Renovate's
  updates of `.github/mirror-images.json` and `mirror-images`' Grype scan, which fails on a fixed vulnerability of
  high severity or above that a review didn't accept.

## Evidence

- **Gate:** `validate` (`.github/workflows/validate.yml`), a required check, runs on every pull request and in the
  merge queue: the agent-customization tests, the tests of `build/Install-Tools.ps1`, `tofu fmt`, the member rule,
  `init`, `validate` and `test` of every component and every live root with mocked providers through
  `build/tofu-strict.ps1`, which fails on a warning, and terraform-docs' check that each generated README is
  current. `Configuration scan`, a job of `validate` that the ruleset requires too, runs Trivy, pinned in
  `.trivy-version` and checked against its release's SHA-256, over the OpenTofu and Kubernetes configuration with the
  checks built into that release, and fails on any finding, whatever its severity, that no `#trivy:ignore` comment
  with its reason suppresses. `build-and-test` (`.github/workflows/ci.yml`), also required, checks the decision index
  and the agent customizations. `deploy` plans each CI root on a pull request that changes `live/` or its workflows,
  and fails its daily run when `main` and the platform have drifted apart.
- **Requirements under test:** `modules/aws-github-oidc`'s `trust_is_pinned_to_exact_immutable_subjects`,
  `sessions_must_name_their_run`, `rejects_wildcard_subjects` and `creates_provider_and_one_role_per_entry`, which
  checks the one-hour session (R2); `live/bootstrap`'s `ci_roles_are_least_privilege` and
  `cloudflare_plan_token_is_read_only` (R3); `modules/aws-state-backend`'s `bucket_is_versioned_private_and_tls_only`
  and `modules/aws-kms-key`'s `key_rotates_and_is_aliased` (R4); `modules/github-repository`'s
  `environments_deploy_only_from_main` and `release_tags_are_immutable`, and `live/bootstrap`'s
  `only_production_requires_review`, which checks that the repository has only the `lab` and `production`
  environments (R5); the `protected_by_default` and `protection_follows_variable` runs and
  `modules/aws-backup-bucket`'s `bucket_is_locked_in_compliance_mode`, `backups_expire_when_their_retention_ends` and
  `writer_cannot_lengthen_retention` (R6); `modules/cloudflare-zone`'s `zone_is_signed_and_hardened` and
  `a_zone_without_mail_refuses_it`, and `live/global`'s `every_alias_forwards_to_the_owner` and
  `unknown_recipients_are_dropped` (R7); and `modules/github-repository`'s `repository_is_hardened` (R8). Each runs
  in `validate`.
- **Static analysis:** with `.github/workflows/codeql.yml`, which runs CodeQL on every pull request, a fork's too, or
  else CodeQL's default setup configured and analyzing at least one language, the repository ruleset blocks a pull
  request that adds a CodeQL alert at warning level or above, or a security alert of any severity
  ([ADR-0005](decisions/project-template/0005-the-default-branch-accepts-changes-only-through-pull-requests.md),
  [ADR-0030](decisions/project-template/0030-the-code-scanning-rule-is-added-only-where-codeql-analyzes-a-language.md),
  [ADR-0044](decisions/project-template/0044-a-fork-pull-request-merges-without-a-bypass.md)).
- **Review:** every change reaches the default branch through a pull request with passing CI and every conversation
  resolved, and the ruleset refuses force pushes and deletion
  ([ADR-0005](decisions/project-template/0005-the-default-branch-accepts-changes-only-through-pull-requests.md),
  [ADR-0014](decisions/project-template/0014-every-pull-request-discussion-is-remediated-and-replied-to-before-it-merges.md)).
  NCode Review reviews each pull request and approves a clean one. As of 2026-11-29 the `default-branch` ruleset
  requires the `validate` and `build-and-test` checks on a branch that is up to date with `main`, a linear history
  of squash merges and no approving review, and has no bypass actor.
- **Dependencies:** pinned, and moved by reviewed updates
  ([ADR-0008](decisions/project-template/0008-external-inputs-are-pinned-and-kept-current.md)) that wait seven days for
  a new version (`.github/dependabot.yml`), past the three days
  [ADR-0009](decisions/project-template/0009-new-dependency-versions-wait-a-cooldown.md) asks for. Dependabot proposes
  the updates for the actions, the live roots' providers and the pre-commit hooks, and each live root's
  `.terraform.lock.hcl` records its providers' checksums for every platform CI and contributors use. Renovate, which
  reads a tag and digest in a JSON list where Dependabot can't, proposes the updates of the third-party images that
  `.github/mirror-images.json` lists, after the same seven days (`.github/renovate.json`). The pins no Dependabot
  ecosystem reads, OpenTofu's, terraform-docs', Trivy's, the dev container's own and the `mirror-images` workflow's
  cosign, Grype and crane, are checked each week by the `tool-pins` workflow, which reports each one behind an
  upstream release past the same cooldown in its run's summary, without failing the run.
- **Response:** [SECURITY.md](../SECURITY.md) defines private reporting, coordinated disclosure and credit.

## Security Reviews

Each security review is recorded here, newest first: its date, who did it, what it covered, the security requirements
and the trust boundary above, and what it found. The OpenSSF Best Practices gold level asks for one in the last five
years.

None recorded yet. A first review, of the requirements and the trust boundary above, is pending.
