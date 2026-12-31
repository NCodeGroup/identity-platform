variable "sync" {
  description = "The Git repository Flux reconciles the cluster from: its `https://` URL, a release tag ref such as `refs/tags/v1.2.3`, the path of the cluster's Kustomization in it, and how often to check it."
  type = object({
    url      = string
    ref      = string
    path     = string
    interval = optional(string, "5m")
  })

  validation {
    condition = (
      startswith(var.sync.url, "https://") &&
      can(regex("^refs/tags/v[0-9]+\\.[0-9]+\\.[0-9]+$", var.sync.ref)) &&
      !startswith(var.sync.path, "/") &&
      !strcontains(var.sync.path, "..") &&
      can(regex("^[0-9]+[smh]$", var.sync.interval))
    )
    error_message = "sync must have an https:// url, a refs/tags/vX.Y.Z ref, a relative path without .., and an interval such as 5m."
  }
}

variable "flux_version" {
  description = "Flux distribution the operator installs, as a semver range such as `2.10.x`."
  type        = string
  default     = "2.10.x"

  validation {
    condition     = can(regex("^2\\.[0-9]+\\.(x|[0-9]+)$", var.flux_version))
    error_message = "flux_version must look like 2.10.x or 2.10.2."
  }
}

variable "operator_version" {
  description = "Version of the Flux Operator, its charts and its manifests artifact."
  type        = string
  default     = "0.65.0"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.operator_version))
    error_message = "operator_version must be a version such as 0.65.0."
  }
}

variable "image_mirror" {
  description = "Registry path that mirrors the operator's and Flux's images as `<image_mirror>/<registry>/<repository>`, such as `ghcr.io/ncodegroup/mirror`, or null to pull them from their publishers' registries."
  type        = string
  default     = null

  validation {
    condition     = var.image_mirror == null || can(regex("^[a-z0-9]+([.-][a-z0-9]+)*(:[0-9]+)?(/[a-z0-9]+([._-][a-z0-9]+)*)*$", var.image_mirror))
    error_message = "image_mirror must be a registry host and path in lower case, such as ghcr.io/ncodegroup/mirror, without a trailing slash."
  }
}

variable "cluster_settings" {
  description = "Values the cluster's Kustomizations substitute through `postBuild.substituteFrom`, written to the `flux-system/cluster-settings` ConfigMap. Never a secret."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for k in keys(var.cluster_settings) : can(regex("^[_A-Za-z][_A-Za-z0-9]*$", k))])
    error_message = "cluster_settings keys must be Flux variable names: letters, digits and underscores, not starting with a digit."
  }
}
