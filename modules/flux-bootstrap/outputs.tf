output "namespace" {
  description = "Namespace that holds Flux and the `cluster-settings` ConfigMap."
  value       = local.namespace
}

output "sync" {
  description = "The repository, ref and path Flux reconciles the cluster from."
  value       = var.sync
}
