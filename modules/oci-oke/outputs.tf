output "cluster_id" {
  description = "OCID of the cluster."
  value       = oci_containerengine_cluster.this.id
}

output "api_private_endpoint" {
  description = "Private address and port of the Kubernetes API endpoint, which a bastion session forwards to."
  value       = try(oci_containerengine_cluster.this.endpoints[0].private_endpoint, null)
}

output "kubernetes_cluster_ca_certificate" {
  description = "PEM of the CA that signs the API endpoint's certificate."
  value       = base64decode(local.kubeconfig.clusters[0].cluster["certificate-authority-data"])
}

output "bastion_id" {
  description = "OCID of the OCI Bastion that reaches the API endpoint."
  value       = oci_bastion_bastion.this.id
}

output "vcn_id" {
  description = "OCID of the cluster's VCN."
  value       = oci_core_vcn.this.id
}

output "load_balancer_subnet_cidr" {
  description = "CIDR block of the public subnet where the cluster's load balancers are created."
  value       = local.lb_cidr
}

output "pods_cidr" {
  description = "CIDR block of the pods' overlay network."
  value       = var.pods_cidr
}
