# external-secrets

[External Secrets Operator](https://external-secrets.io/) for a cluster Flux reconciles: it reads the cluster's and its
cells' secrets from AWS Systems Manager Parameter Store and writes them as Kubernetes Secrets, so Git holds only the
parameters' names
([ADR-1526](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1526-the-platforms-cluster-secrets-reach-each-cluster-from-aws-parameter-store-through-external-secrets-operator.md)).

- **The chart** is External Secrets Operator 3.0.0, pulled from its OCI registry and pinned by digest, with its CRDs.
- **Images from the mirror:** the controller's, the webhook's and the certificate controller's image, External Secrets
  Operator v3.0.0, and the credential helper's come from the platform's mirror, `ghcr.io/ncodegroup/mirror/`, each
  pinned by its publisher's digest, so the cluster's admission policy admits them
  ([ADR-1569](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1569-each-cluster-admits-only-signed-images-from-the-platforms-registry.md));
  [`.github/mirror-images.json`](../../../.github/mirror-images.json) lists each one.
- **The controller reaches AWS through IAM Roles Anywhere:** AWS's credential helper runs beside it as a native
  sidecar, trades the controller's client certificate for a one-hour session of its role, and serves it on the pod's
  loopback, where the AWS SDK reads it as its instance metadata endpoint
  ([ADR-1560](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1560-a-pod-reaches-aws-through-web-identity-or-iam-roles-anywhere.md)).
  The helper's image is AWS's official one.
- **The certificate** is a 24-hour cert-manager certificate for the common name `external-secrets`, from the cluster's
  workload CA, renewed 8 hours before it expires; the helper reads it at each refresh, so a renewal needs no restart.
  Its Secret is mounted only in the helper's container, with mode 0440 and owned by the pod's `fsGroup`, 1000, so only
  the helper's user reads the private key.
- **Each cell reads only its own secrets:** the controller's role may only assume the cells' reader roles, and each
  cell's `SecretStore` names its cell's role, which reads only the cell's prefix
  ([`aws-ssm-secrets`](../../../modules/aws-ssm-secrets)).
- The namespace enforces the restricted Pod Security Standard.

## Usage

A cluster's Kustomization takes this directory and substitutes these variables from `flux-system/cluster-settings`,
which [`flux-bootstrap`](../../../modules/flux-bootstrap) writes:

| Variable                            | Value                                                                       |
| ----------------------------------- | --------------------------------------------------------------------------- |
| `workload_ca_issuer`                | The `ClusterIssuer` of the cluster's workload CA                            |
| `external_secrets_trust_anchor_arn` | `trust_anchor_arn` of the operator's `aws-roles-anywhere-role` instance     |
| `external_secrets_profile_arn`      | `profile_arn` of that instance                                              |
| `external_secrets_role_arn`         | `role_arn` of that instance                                                 |
| `external_secrets_aws_region`       | The trust anchor's region                                                   |

```yaml
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: external-secrets
  namespace: flux-system
spec:
  interval: 1h
  path: ./kubernetes/components/external-secrets
  prune: true
  sourceRef:
    kind: GitRepository
    name: flux-system
  postBuild:
    substituteFrom:
      - kind: ConfigMap
        name: cluster-settings
```
