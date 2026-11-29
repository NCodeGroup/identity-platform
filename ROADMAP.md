# Roadmap

What identity-platform intends to do over the next year. Open issues hold the detail and the current state; this page
is the direction. It is reviewed at least once a year and when a release changes it.

## Scope

identity-platform covers what [README.md](README.md) describes. A feature outside that starts as an issue, where the
maintainers say whether it fits.

## Next Twelve Months

The platform's decisions are ADRs in the library repository, and its pending work is issues there, as
[AGENTS.md](AGENTS.md#rules-and-conventions) says. Each item links the decisions and the issues behind it.

- **Lab and production clusters.** Build the cluster stacks and the `live/` roots that run the lab on OCI OKE Basic
  and production on Akamai LKE
  ([ADR-1521](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1521-the-hosted-platform-runs-production-on-akamai-lke-in-washington-dc-and-its-lab-on-oci-oke-basic-in-phoenix.md)),
  from the same published components and chart a self-hoster uses
  ([ADR-1133](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1133-the-hosted-platform-runs-only-the-published-artifacts-it-offers-self-hosters.md),
  [#87](https://github.com/NCodeGroup/identity/issues/87)). Each cluster reads its secrets from Parameter Store
  through External Secrets Operator
  ([ADR-1526](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1526-the-platforms-cluster-secrets-reach-each-cluster-from-aws-parameter-store-through-external-secrets-operator.md),
  [#927](https://github.com/NCodeGroup/identity/issues/927)), and the AWS KMS root key the host wraps its keys under
  is provisioned with the cluster's access to it ([#177](https://github.com/NCodeGroup/identity/issues/177)).
- **The platform's domains.** Create the zones of the four domains and move Email Routing to them, and name the AWS
  resources for the platform's domain
  ([ADR-1495](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1495-the-hosted-platform-runs-customer-environments-as-tenants-on-production-under-the-ncodeid-net-platform-domain.md),
  [#750](https://github.com/NCodeGroup/identity/issues/750), [#751](https://github.com/NCodeGroup/identity/issues/751)).
  Serve tenant hosts through wildcard records and certificates
  ([#755](https://github.com/NCodeGroup/identity/issues/755)).
- **Mail and telemetry.** Send the platform's mail through Amazon SES
  ([ADR-1528](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1528-the-hosted-platform-sends-its-mail-through-amazon-ses-in-each-cells-region-from-mail-ncodeid-net.md),
  [#928](https://github.com/NCodeGroup/identity/issues/928)), keep each cluster's and cell's metrics within their
  budget, with paging
  ([ADR-1525](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1525-each-cluster-and-cell-keeps-its-metrics-within-a-series-budget-on-grafana-cloud-free-then-pro.md),
  [#929](https://github.com/NCodeGroup/identity/issues/929)), and turn on the product's mail and audit streams
  ([#930](https://github.com/NCodeGroup/identity/issues/930)).
- **Guardrails.** Let `live/bootstrap` manage every rule of the default branch's ruleset
  ([#968](https://github.com/NCodeGroup/identity/issues/968)), and scan the OpenTofu configuration in a required check
  ([ADR-1132](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1132-platform-infrastructure-code-is-public-on-github-and-its-state-and-backups-live-in-aws.md),
  [#969](https://github.com/NCodeGroup/identity/issues/969)).
- **Supply chain.** Keep external inputs pinned and current
  ([project-template ADR-0008](docs/decisions/project-template/0008-external-inputs-are-pinned-and-kept-current.md)),
  and raise the OpenSSF Scorecard score where the repository controls it
  ([project-template ADR-0020](docs/decisions/project-template/0020-github-projects-are-scored-by-openssf-scorecard.md)).
- **OpenSSF Best Practices.** Register the project and show its badge
  ([#967](https://github.com/NCodeGroup/identity/issues/967)), and reach the silver level, which needs a second owner
  for continuity ([GOVERNANCE.md](GOVERNANCE.md#continuity),
  [docs/best-practices-badge.md](docs/best-practices-badge.md)).
- **After the first stable release.** Work that starts once NCode.Identity is stable and may run past these twelve
  months: manage the fleet of cells ([#845](https://github.com/NCodeGroup/identity/issues/845)), run a second region
  as a reference deployment ([#837](https://github.com/NCodeGroup/identity/issues/837)), and let a tenant serve its
  issuer on a custom domain it verifies ([#756](https://github.com/NCodeGroup/identity/issues/756)).

## Not Planned

Each of these is ruled out by a decision record; changing that needs a new one.

- Platform environments for a customer's dev, test or staging: they are tenants on production, and the platform has
  only `production`, `lab` and ephemeral `ci`
  ([ADR-1495](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1495-the-hosted-platform-runs-customer-environments-as-tenants-on-production-under-the-ncodeid-net-platform-domain.md)).
- Private, platform-only deployment code, or components for vendors the platform doesn't run
  ([ADR-1133](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1133-the-hosted-platform-runs-only-the-published-artifacts-it-offers-self-hosters.md)).
- `helm_release` resources for in-cluster components, which stay Kustomize bases that GitOps applies, and a release
  tag per component, since the repository releases with one version
  ([ADR-1133](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1133-the-hosted-platform-runs-only-the-published-artifacts-it-offers-self-hosters.md)).
- A private repository, the infrastructure on GitLab, state committed to Git, or state and backups in Cloudflare R2
  ([ADR-1132](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1132-platform-infrastructure-code-is-public-on-github-and-its-state-and-backups-live-in-aws.md)).
- Secrets in Git, even encrypted with SOPS or Sealed Secrets, and a secret store the platform must run or pay for per
  secret, such as Vault, OpenBao or AWS Secrets Manager
  ([ADR-1526](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1526-the-platforms-cluster-secrets-reach-each-cluster-from-aws-parameter-store-through-external-secrets-operator.md)).
- Timestamps, commit SHAs, run IDs or release versions in resource tags: provenance comes from attestations and audit
  logs
  ([ADR-1135](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1135-platform-resources-carry-one-stable-tag-set-and-provenance-comes-from-attestations-and-audit-logs.md)).
