locals {
  namespace  = "flux-system"
  repository = "oci://ghcr.io/controlplaneio-fluxcd/charts"

  instance_values = {
    instance = {
      distribution = {
        version  = var.flux_version
        registry = "ghcr.io/fluxcd"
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
