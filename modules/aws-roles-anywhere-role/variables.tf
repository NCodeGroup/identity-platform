variable "name" {
  description = "Name of the IAM role, the Roles Anywhere trust anchor, and the Roles Anywhere profile (for example `example-lab-external-secrets`)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,63}$", var.name))
    error_message = "name must be lowercase kebab-case, at most 64 characters."
  }
}

variable "workload_ca_certificate_pem" {
  description = "PEM of the public certificate of the CA that signs the workload's client certificate. The trust anchor trusts exactly this CA."
  type        = string

  validation {
    condition     = startswith(trimspace(var.workload_ca_certificate_pem), "-----BEGIN CERTIFICATE-----")
    error_message = "workload_ca_certificate_pem must be a PEM-encoded certificate."
  }
}

variable "certificate_common_name" {
  description = "Common name (CN) of the workload's client certificate. Only a certificate with this subject can assume the role."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$", var.certificate_common_name))
    error_message = "certificate_common_name must be a plain common name without wildcards, at most 64 characters."
  }
}

variable "policy_json" {
  description = "IAM policy of the role: everything the workload may do."
  type        = string

  validation {
    condition     = can(jsondecode(var.policy_json))
    error_message = "policy_json must be a JSON policy document."
  }
}

variable "session_duration_seconds" {
  description = "Lifetime of the credentials the Roles Anywhere profile issues (900-3600 seconds); the role itself allows sessions up to 3600 seconds."
  type        = number
  default     = 3600

  validation {
    condition     = var.session_duration_seconds >= 900 && var.session_duration_seconds <= 3600
    error_message = "session_duration_seconds must be between 900 and 3600."
  }
}

variable "purpose" {
  description = "Purpose of the role, used as the `role` tag of every resource (for example `root-key-access`)."
  type        = string
  default     = "workload-identity"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,39}$", var.purpose))
    error_message = "purpose must be lowercase kebab-case, at most 40 characters."
  }
}

variable "data_classification" {
  description = "Classification of the data the role reaches, used as the `data_classification` tag of every resource."
  type        = string
  default     = "restricted"

  validation {
    condition     = contains(["public", "internal", "confidential", "restricted"], var.data_classification)
    error_message = "data_classification must be public, internal, confidential, or restricted."
  }
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}
