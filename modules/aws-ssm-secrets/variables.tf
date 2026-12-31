variable "name" {
  description = "Name of the reader role and the key's alias (for example `example-lab-cell-1-secrets`)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,63}$", var.name))
    error_message = "name must be lowercase kebab-case, at most 64 characters."
  }
}

variable "prefix" {
  description = "Parameter Store path that holds the secrets, without a trailing slash (for example `/example-platform/lab/cells/cell-1`)."
  type        = string

  validation {
    condition     = can(regex("^(/[a-z0-9][a-z0-9-]*){1,10}$", var.prefix)) && length(var.prefix) <= 200
    error_message = "prefix must be a path of lowercase kebab-case segments, such as /example/lab/cells/cell-1, at most 200 characters."
  }
}

variable "reader_principal_arns" {
  description = "IAM roles that may assume the reader role, such as the role of the cluster's External Secrets Operator."
  type        = list(string)

  validation {
    condition     = length(var.reader_principal_arns) > 0 && alltrue([for a in var.reader_principal_arns : can(regex("^arn:aws[a-z-]*:iam::[0-9]{12}:role/.+$", a))])
    error_message = "reader_principal_arns must list at least one IAM role ARN."
  }
}

variable "generated_secrets" {
  description = "Secrets OpenTofu generates, keyed by their name under `prefix`. Each value is written through a write-only argument, so it is in neither the plan nor the state; raise `version` to write a new value."
  type = map(object({
    length  = optional(number, 32)
    special = optional(bool, false)
    version = optional(number, 1)
  }))
  default = {}

  validation {
    condition     = alltrue([for k, v in var.generated_secrets : can(regex("^[a-z0-9][a-z0-9-]*(/[a-z0-9][a-z0-9-]*)*$", k)) && v.length >= 16 && v.version >= 1])
    error_message = "generated_secrets keys must be lowercase kebab-case paths, each at least 16 characters long with a version of 1 or more."
  }
}

variable "deletion_window_in_days" {
  description = "Waiting period before a scheduled deletion of the key takes effect (7-30 days)."
  type        = number
  default     = 30

  validation {
    condition     = var.deletion_window_in_days >= 7 && var.deletion_window_in_days <= 30
    error_message = "deletion_window_in_days must be between 7 and 30."
  }
}

variable "deletion_protection" {
  description = "Protect the key from deletion: blocks `tofu destroy` of this component. Set false only for disposable environments."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
