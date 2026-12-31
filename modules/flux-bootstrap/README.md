# flux-bootstrap

Installs the [Flux Operator](https://fluxoperator.dev/) and one `FluxInstance` from OpenTofu; from then on Flux
reconciles everything else in the cluster from a release tag of a Git repository
([ADR-1134](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1134-the-platform-and-the-host-follow-written-cloud-native-operating-principles.md)).

- **No push to Git:** `flux bootstrap` commits to the repository, whose `main` takes only pull requests, so the
  operator and the instance are Helm releases instead.
- **Released tags only:** `sync.ref` must be a `refs/tags/vX.Y.Z` tag, so a cluster runs only released configuration
  ([ADR-1133](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1133-the-hosted-platform-runs-only-the-published-artifacts-it-offers-self-hosters.md)).
- **Pinned operator:** the operator's charts and the manifests it installs Flux from are pinned to `operator_version`,
  and the Flux distribution to the `flux_version` range.
- **Mirrored images:** with `image_mirror`, such as `ghcr.io/ncodegroup/mirror`, the operator's image and Flux's are
  pulled from `<image_mirror>/<registry>/<repository>`, which the platform's `mirror-images` workflow fills and signs
  ([ADR-1569](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1569-each-cluster-admits-only-signed-images-from-the-platforms-registry.md)).
  Flux's distribution is named as the `upstream-alpine` variant, whose images the operator pins by their publishers'
  digests and which it already picks for `ghcr.io/fluxcd`, so a mirror changes only where the images come from.
  Before raising `operator_version`, add the operator's image and the Flux images its manifests artifact names for the
  Flux version it installs to `.github/mirror-images.json`.
- **Network policy:** Flux's controllers run behind the network policy the instance installs.
- **Cluster settings:** `cluster_settings` is written to the `flux-system/cluster-settings` ConfigMap, which the
  cluster's Kustomizations read through `postBuild.substituteFrom`. It holds no secret: secrets reach a cluster through
  External Secrets Operator
  ([ADR-1526](https://github.com/NCodeGroup/Identity/blob/main/docs/decisions/1526-the-platforms-cluster-secrets-reach-each-cluster-from-aws-parameter-store-through-external-secrets-operator.md)).
- A public repository needs no pull secret.

## Usage

```hcl
module "flux" {
  source = "git::https://github.com/NCodeGroup/identity-platform.git//modules/flux-bootstrap?ref=<version>"

  sync = {
    url  = "https://github.com/ExampleOrg/example-infra"
    ref  = "refs/tags/v1.2.3"
    path = "kubernetes/clusters/example"
  }

  cluster_settings = {
    acme_email = "ops@example.com"
  }
}
```

The calling root configures the `helm` and `kubernetes` providers for the cluster.

<!-- BEGIN_TF_DOCS -->
<!-- prettier-ignore-start -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.13.0 |
| helm | >= 3.0, < 4.0 |
| kubernetes | >= 3.0, < 4.0 |

## Providers

| Name | Version |
| ---- | ------- |
| helm | >= 3.0, < 4.0 |
| kubernetes | >= 3.0, < 4.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [helm_release.instance](https://registry.terraform.io/providers/hashicorp/helm/latest/docs/resources/release) | resource |
| [helm_release.operator](https://registry.terraform.io/providers/hashicorp/helm/latest/docs/resources/release) | resource |
| [kubernetes_config_map_v1.cluster_settings](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs/resources/config_map_v1) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| sync | The Git repository Flux reconciles the cluster from: its `https://` URL, a release tag ref such as `refs/tags/v1.2.3`, the path of the cluster's Kustomization in it, and how often to check it. | ```object({ url = string ref = string path = string interval = optional(string, "5m") })``` | n/a | yes |
| cluster\_settings | Values the cluster's Kustomizations substitute through `postBuild.substituteFrom`, written to the `flux-system/cluster-settings` ConfigMap. Never a secret. | `map(string)` | `{}` | no |
| flux\_version | Flux distribution the operator installs, as a semver range such as `2.10.x`. | `string` | `"2.10.x"` | no |
| image\_mirror | Registry path that mirrors the operator's and Flux's images as `<image_mirror>/<registry>/<repository>`, such as `ghcr.io/ncodegroup/mirror`, or null to pull them from their publishers' registries. | `string` | `null` | no |
| operator\_version | Version of the Flux Operator, its charts and its manifests artifact. | `string` | `"0.65.0"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| namespace | Namespace that holds Flux and the `cluster-settings` ConfigMap. |
| sync | The repository, ref and path Flux reconciles the cluster from. |
<!-- prettier-ignore-end -->
<!-- END_TF_DOCS -->
