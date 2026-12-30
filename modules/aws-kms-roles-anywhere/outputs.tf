output "trust_anchor_arn" {
  description = "ARN of the Roles Anywhere trust anchor."
  value       = aws_rolesanywhere_trust_anchor.this.arn
}

output "profile_arn" {
  description = "ARN of the Roles Anywhere profile."
  value       = aws_rolesanywhere_profile.this.arn
}

output "role_arn" {
  description = "ARN of the IAM role the workload assumes."
  value       = aws_iam_role.this.arn
}
