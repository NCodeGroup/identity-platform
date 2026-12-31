### Added

- `oci-oke`: An OCI OKE Basic cluster with the flannel overlay, its VCN and one node pool, for the lab: the API endpoint
  is private, and only the workers and a session of the OCI Bastion, which admits `api_client_cidrs`, reach it; the
  workers have no public address; and the public load balancer subnet admits only ports 80 and 443
  ([NCodeGroup/identity#1333](https://github.com/NCodeGroup/identity/issues/1333),
  [ADR-1521](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1521-the-hosted-platform-runs-production-on-akamai-lke-in-washington-dc-and-its-lab-on-oci-oke-basic-in-phoenix.md),
  [ADR-1559](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1559-the-pipeline-reaches-the-lab-clusters-api-through-an-oci-bastion-session.md)).
- `flux-bootstrap`: Installs the Flux Operator 0.65.0 and one FluxInstance that syncs a release tag of a Git
  repository, and writes the `flux-system/cluster-settings` ConfigMap the cluster's Kustomizations substitute from
  ([NCodeGroup/identity#1333](https://github.com/NCodeGroup/identity/issues/1333)).
- `aws-ssm-secrets`: A cell's, or a cluster's, Parameter Store prefix, its own KMS key, the reader role a cluster's
  External Secrets Operator assumes, which reads and decrypts only that prefix, and secrets OpenTofu generates and
  writes through write-only arguments, so they are in neither the plan nor the state
  ([NCodeGroup/identity#927](https://github.com/NCodeGroup/identity/issues/927),
  [ADR-1526](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1526-the-platforms-cluster-secrets-reach-each-cluster-from-aws-parameter-store-through-external-secrets-operator.md)).
- `aws-roles-anywhere-role`: An IAM Roles Anywhere trust anchor, role and profile for a workload outside AWS, with
  the policy the caller gives ([NCodeGroup/identity#927](https://github.com/NCodeGroup/identity/issues/927)).
- `external-secrets`: The in-cluster component `kubernetes/components/external-secrets`, External Secrets Operator
  3.0.0 pinned by digest, whose controller reaches AWS through IAM Roles Anywhere with AWS's credential helper as a
  native sidecar; `validate` builds every directory under `kubernetes/components/`
  ([NCodeGroup/identity#927](https://github.com/NCodeGroup/identity/issues/927)).
- `github-repository`: `code_scanning_tools` adds a code scanning rule to the `default-branch` ruleset that blocks a
  pull request adding an alert at each tool's thresholds; it adds none by default
  ([NCodeGroup/identity#968](https://github.com/NCodeGroup/identity/issues/968)).
- `github-repository`: `merge_queue` adds a squash merge queue to the `default-branch` ruleset,
  `require_last_push_approval` requires the last push to a pull request to be approved by someone else,
  `required_status_check_integrations` pins a required check to the app that must report it, such as GitHub Actions,
  and `strict_required_status_checks = false` lets a pull request merge without being up to date with the default
  branch; by default each leaves the ruleset as it is
  ([NCodeGroup/identity#968](https://github.com/NCodeGroup/identity/issues/968)).
- `cloudflare-zone`: `redirect_url` redirects the apex and `www.` with a 301 to another origin, keeping the path and
  query string; such a zone turns Universal SSL on and lists Cloudflare's CAs in its CAA records
  ([NCodeGroup/identity#750](https://github.com/NCodeGroup/identity/issues/750)).
- `ci`: The `Configuration scan` check, a job of `validate`, scans the OpenTofu and Kubernetes configuration with
  Trivy, pinned in `.trivy-version` and checked against its release's SHA-256, and fails on every finding that no
  `#trivy:ignore` comment suppresses with its reason; the dev container and the Copilot cloud agent install the same
  Trivy ([NCodeGroup/identity#969](https://github.com/NCodeGroup/identity/issues/969)).
- `ci`: The weekly `tool-pins` workflow reports, in its summary and as warnings, each pin of OpenTofu, terraform-docs,
  Trivy, tenv, uv and pre-commit that is behind an upstream release at least seven days old, and never fails on one
  ([NCodeGroup/identity#985](https://github.com/NCodeGroup/identity/issues/985)).

### Changed

- `aws-backup-bucket`: **Breaking:** The bucket keeps each backup for `default_retention_days`, 14 by default, and a day
  more at most: a lifecycle rule hides each object under `prefix` behind a delete marker once its Object Lock retention
  ends and deletes its version a day later, the monthly tier and its archive copy are gone, and the writer can no longer
  lengthen an object's retention. Rename `daily_prefix` to `prefix`, and drop `daily_expiration_days`, `monthly_prefix`,
  `monthly_archive_after_days` and `monthly_expiration_days`
  ([NCodeGroup/identity#1278](https://github.com/NCodeGroup/identity/issues/1278),
  [ADR-1557](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1557-the-hosted-platform-keeps-backups-for-at-most-14-days.md)).
- `cloudflare-zone`: **Breaking:** A zone publishes a null MX record and an SPF record that authorizes no sender
  unless `receives_mail` is `true`; set it for a zone whose Email Routing receives mail
  ([NCodeGroup/identity#750](https://github.com/NCodeGroup/identity/issues/750)).
- `aws-kms-key`: The key policy is written out as AWS's default, which lets the account's IAM policies grant access to
  the key, so a role's IAM policy, such as `aws-kms-roles-anywhere`'s, takes effect; a live key's plan shows no change
  ([NCodeGroup/identity#1352](https://github.com/NCodeGroup/identity/issues/1352)).
- `bootstrap`: The `default-branch` ruleset requires the `Configuration scan` check beside `validate`
  ([NCodeGroup/identity#969](https://github.com/NCodeGroup/identity/issues/969)).
