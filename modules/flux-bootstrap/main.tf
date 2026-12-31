locals {
  namespace  = "flux-system"
  repository = "oci://ghcr.io/controlplaneio-fluxcd/charts"

  # With a mirror, each image is pulled from <image_mirror>/<registry>/<repository> (ADR-1569). The operator infers the
  # variant only from its publishers' registries, and for ghcr.io/fluxcd it picks upstream-alpine, the upstream images
  # whose digests its manifests pin; a mirror needs it named, and naming it changes nothing without one.
  image_prefix   = var.image_mirror == null ? "" : "${var.image_mirror}/"
  flux_registry  = "${local.image_prefix}ghcr.io/fluxcd"
  operator_image = "${local.image_prefix}ghcr.io/controlplaneio-fluxcd/flux-operator"

  instance_values = {
    instance = {
      distribution = {
        version  = var.flux_version
        registry = local.flux_registry
        variant  = "upstream-alpine"
        artifact = "oci://ghcr.io/controlplaneio-fluxcd/flux-operator-manifests:v${var.operator_version}"
      }
      components = ["source-controller", "kustomize-controller", "helm-controller", "notification-controller"]
      cluster = {
        type          = "kubernetes"
        networkPolicy = true
      }
      sync = {
        kind     = "GitRepository"
        url      = var.sync.url
        ref      = var.sync.ref
        path     = var.sync.path
        interval = var.sync.interval
      }
    }
  }
}

# flux_bootstrap_git would push to the repository, whose main branch takes only pull requests, so OpenTofu installs the
# operator and one FluxInstance, and Flux reconciles the rest from a release tag (ADR-1134).
resource "helm_release" "operator" {
  name             = "flux-operator"
  namespace        = local.namespace
  create_namespace = true
  repository       = local.repository
  chart            = "flux-operator"
  version          = var.operator_version
  timeout          = 900
  values           = [yamlencode({ image = { repository = local.operator_image } })]
}

resource "helm_release" "instance" {
  name       = "flux"
  namespace  = local.namespace
  repository = local.repository
  chart      = "flux-instance"
  version    = var.operator_version
  timeout    = 900
  values     = [yamlencode(local.instance_values)]

  depends_on = [helm_release.operator]
}

resource "kubernetes_config_map_v1" "cluster_settings" {
  metadata {
    name      = "cluster-settings"
    namespace = local.namespace
  }

  data = var.cluster_settings

  depends_on = [helm_release.operator]
}
