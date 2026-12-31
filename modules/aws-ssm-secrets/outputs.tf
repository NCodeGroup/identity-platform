output "prefix" {
  description = "Parameter Store path that holds the secrets."
  value       = var.prefix
}

output "key_arn" {
  description = "ARN of the key that encrypts the parameters."
  value       = module.key.key_arn
}

output "reader_role_arn" {
  description = "ARN of the role a SecretStore assumes to read the parameters."
  value       = aws_iam_role.reader.arn
}

output "generated_parameter_names" {
  description = "Names of the parameters OpenTofu generated, keyed as `generated_secrets` is."
  value       = { for k, p in aws_ssm_parameter.generated : k => p.name }
}
