output "trust_anchor_arn" {
  description = "ARN of the Roles Anywhere trust anchor."
  value       = module.role.trust_anchor_arn
}

output "profile_arn" {
  description = "ARN of the Roles Anywhere profile."
  value       = module.role.profile_arn
}

output "role_arn" {
  description = "ARN of the IAM role the workload assumes."
  value       = module.role.role_arn
}
