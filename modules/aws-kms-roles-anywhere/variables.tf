variable "name" {
  description = "Name of the IAM role, the Roles Anywhere trust anchor, and the Roles Anywhere profile (for example `ncode-identity-lab-root-key`)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,63}$", var.name))
    error_message = "name must be lowercase kebab-case, at most 64 characters."
  }
}

variable "key_arn" {
  description = "ARN of the KMS key the workload may use, and nothing else."
  type        = string

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:[0-9]{12}:key/[0-9a-f-]+$", var.key_arn))
    error_message = "key_arn must be the ARN of a KMS key, not an alias."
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
  default     = "ncode-identity-host"

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$", var.certificate_common_name))
    error_message = "certificate_common_name must be a plain common name without wildcards, at most 64 characters."
  }
}

variable "encryption_context_key" {
  description = "The one encryption-context key every request must carry; the role's policy allows a request only when its encryption context carries just this key."
  type        = string
  default     = "ncode-identity:root-context"

  validation {
    condition     = can(regex("^[A-Za-z0-9:_./=+@-]{1,128}$", var.encryption_context_key))
    error_message = "encryption_context_key must be a valid encryption-context key."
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

variable "data_classification" {
  description = "Classification of the data the key protects."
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
