# Assurance Case

This page states identity-platform's security requirements, the threats it considers, and why the design and the way it
is built meet them. [architecture.md](architecture.md) describes the components; [README.md](../README.md) is the
user-facing summary.

## Security Requirements

The requirements follow the guardrails of
[ADR-1132](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1132-platform-infrastructure-code-is-public-on-github-and-its-state-and-backups-live-in-aws.md):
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
  ([ADR-1135](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1135-platform-resources-carry-one-stable-tag-set-and-provenance-comes-from-attestations-and-audit-logs.md)).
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
  [ADR-1133](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1133-the-hosted-platform-runs-only-the-published-artifacts-it-offers-self-hosters.md))
  and the `release-tags` ruleset keeps from being moved or deleted, and each live root pins its providers' checksums
  in `.terraform.lock.hcl`, which `init -lockfile=readonly` holds it to.
- **R6.** Stateful resources resist deletion, and backups can't be deleted early. Every stateful component takes
  `deletion_protection`, `true` by default, which adds a `prevent_destroy` guard so a plan that destroys it fails, turns
  `force_destroy` off and archives a repository instead of deleting it; a KMS key waits the longest window, 30 days,
  before it is deleted. The backup bucket (`modules/aws-backup-bucket`) locks each object in Object Lock's compliance
  mode, so no credential can delete a backup before its retention ends; it uses S3-managed encryption, so a KMS key
  scheduled for deletion can't make locked backups unreadable; and it offers the backup job a write-only policy that
  can add objects but never read, list or delete one.
- **R7.** The platform's zone is signed, and its mail is receive-only. `modules/cloudflare-zone` turns DNSSEC on,
  publishes CAA records that name only the configured certificate authorities, for wildcard names too, with an `iodef`
  address, turns Universal SSL off so Cloudflare adds no CAA records of its own, and publishes DMARC `p=reject` with
  strict alignment for the apex and its subdomains. `live/global` forwards only the exact aliases it lists, without
  plus-addressing, and drops all other mail.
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
`lab` environment has no reviewer. `live/bootstrap` declares the `validate` check alone and no code-scanning rule, so
its next apply would drop the other two until
[NCodeGroup/identity#968](https://github.com/NCodeGroup/identity/issues/968) lands, and no check scans the OpenTofu
configuration yet, which ADR-1132 asks for ([NCodeGroup/identity#969](https://github.com/NCodeGroup/identity/issues/969)).
No database runs yet, so no backup is written and no restore has been drilled. A workflow outside the protected
environments holds at most the plan role's read access, as ADR-1132 accepts.

## Threat Model

The trust boundary is the platform's control plane. Inside it are `main` and the workflows it holds, the platform's
AWS account, its Cloudflare account and the GitHub organization's settings, which the owner administers. What crosses
it: pull requests, untrusted until they merge; GitHub's OIDC tokens, which AWS STS exchanges for a role's session; the
vendor tokens a job reads from SSM; and the providers, actions and OpenTofu release CI runs, each pinned. Out of scope:
a compromise of GitHub, AWS or Cloudflare themselves, or of the owner's accounts, and a maintainer acting against the
platform ([SECURITY.md](../SECURITY.md)).

| Threat | In scope | Countered by |
| --- | --- | --- |
| A credential, state, plan or backup is committed or published | Yes | R1, and R4: a plan leaves its job only as the encrypted file |
| A fork's pull request runs with cloud credentials | Yes | R8: no OIDC token for a fork, and a maintainer approves an outside contributor's runs first; R2: each role trusts exact subjects of this repository alone |
| A leaked CI credential is reused later | Yes | R2: sessions last one hour; R3: Cloudflare tokens expire and rotate |
| A workflow or action outside the protected environments is compromised | Yes | R3 bounds it to the read-only plan role, as ADR-1132 accepts; R8 pins every action by commit SHA; see [Security Reviews](#security-reviews) |
| A change reaches production without review | Yes | R5 |
| State or a plan is read from S3 or the artifact store | Yes | R4: it needs both access to the object and `kms:Decrypt` on the state key |
| State is lost, corrupted or rolled back | Yes | R4: versioning keeps 90 days of history; R6: the bucket can't be destroyed while protected |
| Backups are deleted or encrypted for ransom | Yes | R6: Object Lock in compliance mode and a write-only writer |
| A component changes under a live root, or a provider is swapped | Yes | R5: released, immutable tags and provider checksums |
| An upstream action, provider or tool is compromised | Partly | R5 and R8: every one is pinned, and Dependabot moves a pin only after a seven-day cooldown in a reviewed pull request; a pinned version that was already malicious isn't caught |
| The zone is hijacked, a certificate is mis-issued for it, or mail is spoofed from it | Yes | R7 |
| An apply destroys a stateful resource | Yes | R6's guards make that plan fail, and R5 holds a `production` apply until its reviewer approves the plan |
| A compromise of the lab reaches production | Yes | R3: the lab's role reaches only the lab's state and secrets |
| A maintainer merges or applies a harmful change | No | Out of scope: the checks, NCode Review and the `production` approval reduce the chance, and [GOVERNANCE.md](../GOVERNANCE.md) says who does what |

## Secure Design Principles Applied

[//]: # "Maintainers: say how the design applies economy of mechanism, fail-safe defaults, complete mediation, least
privilege and open design."

Not written yet.

## Common Weaknesses Countered

[//]: # "Maintainers: list the CWE ids the design counters, each with the requirement that counters it."

Not written yet.

## Evidence

[//]: # "Maintainers: add the tests and the coverage the project keeps."

- **Gate:** CI runs the project's commands on every pull request.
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
  NCode Review reviews each pull request and approves a clean one.
- **Dependencies:** pinned, and moved by reviewed updates
  ([ADR-0008](decisions/project-template/0008-external-inputs-are-pinned-and-kept-current.md)) that wait three days for
  a new version ([ADR-0009](decisions/project-template/0009-new-dependency-versions-wait-a-cooldown.md)). Dependabot proposes the updates.
- **Response:** [SECURITY.md](../SECURITY.md) defines private reporting, coordinated disclosure and credit.

## Security Reviews

[//]: # "Maintainers: record each security review, newest first: its date, who did it, what it covered (the security requirements and the trust boundary above) and what it found. The OpenSSF Best Practices gold level asks for one in the last five years."

None recorded yet.
