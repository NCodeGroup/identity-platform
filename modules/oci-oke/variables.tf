variable "name" {
  description = "Name of the cluster; every other resource's display name starts with it (for example `example-lab`)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,39}$", var.name))
    error_message = "name must be lowercase kebab-case, at most 40 characters."
  }
}

variable "compartment_id" {
  description = "OCID of the compartment that holds the cluster and its network."
  type        = string

  validation {
    condition     = can(regex("^ocid1\\.(compartment|tenancy)\\.", var.compartment_id))
    error_message = "compartment_id must be the OCID of a compartment or tenancy."
  }
}

variable "kubernetes_version" {
  description = "Kubernetes version of the control plane and the node pool, as OKE names it (for example `v1.34.1`)."
  type        = string

  validation {
    condition     = can(regex("^v[0-9]+\\.[0-9]+\\.[0-9]+$", var.kubernetes_version))
    error_message = "kubernetes_version must look like v1.34.1."
  }
}

variable "availability_domains" {
  description = "Availability domains the node pool spreads its nodes over (for example `Abcd:PHX-AD-1`)."
  type        = list(string)

  validation {
    condition     = length(var.availability_domains) >= 1 && length(var.availability_domains) <= 3
    error_message = "availability_domains must list one to three availability domains."
  }
}

variable "node_pool" {
  description = "The node pool: its shape, the number of nodes, each node's OCPUs and memory, the OCID of its node image, and an optional boot volume size."
  type = object({
    shape                   = string
    count                   = number
    ocpus                   = number
    memory_in_gbs           = number
    image_id                = string
    boot_volume_size_in_gbs = optional(number)
  })

  validation {
    condition     = can(regex("^ocid1\\.image\\.", var.node_pool.image_id)) && var.node_pool.count >= 1
    error_message = "node_pool must name an image OCID and at least one node."
  }
}

variable "api_client_cidrs" {
  description = "CIDR blocks the OCI Bastion admits. The API endpoint is private, so a bastion session is the only way to reach it from outside the VCN. `0.0.0.0/0` opens the bastion to the whole internet: list only the addresses that start sessions."
  type        = list(string)

  validation {
    condition     = length(var.api_client_cidrs) > 0 && alltrue([for c in var.api_client_cidrs : can(cidrhost(c, 0))])
    error_message = "api_client_cidrs must list at least one CIDR block."
  }
}

variable "load_balancer_allowed_cidrs" {
  description = "CIDR blocks that may reach the public load balancer on ports 80 and 443."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = alltrue([for c in var.load_balancer_allowed_cidrs : can(cidrhost(c, 0))])
    error_message = "load_balancer_allowed_cidrs must list CIDR blocks."
  }
}

variable "vcn_cidr" {
  description = "CIDR block of the VCN, a /16; the API endpoint, bastion, node and load balancer subnets are carved from it."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vcn_cidr)) && endswith(var.vcn_cidr, "/16")
    error_message = "vcn_cidr must be a /16 CIDR block."
  }
}

variable "pods_cidr" {
  description = "CIDR block of the pods' flannel overlay network."
  type        = string
  default     = "10.244.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.pods_cidr))
    error_message = "pods_cidr must be a CIDR block."
  }
}

variable "services_cidr" {
  description = "CIDR block of the Kubernetes services."
  type        = string
  default     = "10.96.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.services_cidr))
    error_message = "services_cidr must be a CIDR block."
  }
}

variable "deletion_protection" {
  description = "Protect the cluster from deletion: blocks `tofu destroy` of this component. Set false only for disposable clusters."
  type        = bool
  default     = true
}

variable "tags" {
  description = "OCI freeform tags applied to every resource."
  type        = map(string)
  default     = {}
}
