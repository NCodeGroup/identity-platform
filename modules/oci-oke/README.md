# oci-oke

An OCI Container Engine for Kubernetes (OKE) Basic cluster with its network and one node pool, for the platform's lab
([ADR-1521](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1521-the-hosted-platform-runs-production-on-akamai-lke-in-washington-dc-and-its-lab-on-oci-oke-basic-in-phoenix.md)).
Two Ampere A1 nodes of 1 OCPU and 6 GB each, in two availability domains, fit OCI's Always Free allowance, and a Basic
cluster's control plane costs nothing.

- **Basic cluster with flannel:** `BASIC_CLUSTER` and the flannel overlay, in one VCN carved into an API endpoint
  subnet, a bastion subnet, a node subnet and a public load balancer subnet.
- **Private API endpoint:** the endpoint has no public IP, and its network security group admits only the workers and
  the bastion's subnet. A run reaches it through a port-forwarding session of the OCI Bastion, which admits only
  `api_client_cidrs` and ends each session after 30 minutes
  ([ADR-1559](https://github.com/NCodeGroup/identity/blob/main/docs/decisions/1559-the-pipeline-reaches-the-lab-clusters-api-through-an-oci-bastion-session.md)).
- **Private workers:** no node has a public address; they reach the internet through a NAT gateway and Oracle's
  services through a service gateway.
- **Load balancers:** the public subnet takes the network load balancer a `LoadBalancer` Service creates, and admits
  only ports 80 and 443 from `load_balancer_allowed_cidrs`.
- **Security lists:** each subnet has its own, and the VCN's default list, which admits SSH from anywhere, is emptied.
- A Basic cluster has no OIDC discovery, so a workload reaches AWS through IAM Roles Anywhere, with the
  `aws-roles-anywhere-role` component.
- While `deletion_protection` is `true`, a guard resource makes `tofu destroy` fail.

## Usage

```hcl
module "cluster" {
  source = "git::https://github.com/NCodeGroup/identity-platform.git//modules/oci-oke?ref=<version>"

  name                 = "example-lab"
  compartment_id       = var.compartment_id
  kubernetes_version   = "v1.34.1"
  availability_domains = ["Abcd:PHX-AD-1", "Abcd:PHX-AD-2"]
  api_client_cidrs     = ["203.0.113.0/24"]

  node_pool = {
    shape         = "VM.Standard.A1.Flex"
    count         = 2
    ocpus         = 1
    memory_in_gbs = 6
    image_id      = var.node_image_id
  }
}
```

<!-- BEGIN_TF_DOCS -->
<!-- prettier-ignore-start -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.13.0 |
| oci | >= 10.0, < 11.0 |

## Providers

| Name | Version |
| ---- | ------- |
| oci | >= 10.0, < 11.0 |
| terraform | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [oci_bastion_bastion.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/bastion_bastion) | resource |
| [oci_containerengine_cluster.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/containerengine_cluster) | resource |
| [oci_containerengine_node_pool.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/containerengine_node_pool) | resource |
| [oci_core_default_security_list.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_default_security_list) | resource |
| [oci_core_internet_gateway.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_internet_gateway) | resource |
| [oci_core_nat_gateway.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_nat_gateway) | resource |
| [oci_core_network_security_group.api](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_network_security_group) | resource |
| [oci_core_network_security_group_security_rule.api](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_network_security_group_security_rule) | resource |
| [oci_core_route_table.private](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_route_table) | resource |
| [oci_core_route_table.public](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_route_table) | resource |
| [oci_core_security_list.api](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_security_list) | resource |
| [oci_core_security_list.bastion](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_security_list) | resource |
| [oci_core_security_list.load_balancers](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_security_list) | resource |
| [oci_core_security_list.nodes](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_security_list) | resource |
| [oci_core_service_gateway.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_service_gateway) | resource |
| [oci_core_subnet.api](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_subnet) | resource |
| [oci_core_subnet.bastion](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_subnet) | resource |
| [oci_core_subnet.load_balancers](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_subnet) | resource |
| [oci_core_subnet.nodes](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_subnet) | resource |
| [oci_core_vcn.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_vcn) | resource |
| [terraform_data.deletion_guard](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/resources/data) | resource |
| [oci_containerengine_cluster_kube_config.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/data-sources/containerengine_cluster_kube_config) | data source |
| [oci_core_services.all](https://registry.terraform.io/providers/oracle/oci/latest/docs/data-sources/core_services) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| api\_client\_cidrs | CIDR blocks the OCI Bastion admits. The API endpoint is private, so a bastion session is the only way to reach it from outside the VCN. `0.0.0.0/0` opens the bastion to the whole internet: list only the addresses that start sessions. | `list(string)` | n/a | yes |
| availability\_domains | Availability domains the node pool spreads its nodes over (for example `Abcd:PHX-AD-1`). | `list(string)` | n/a | yes |
| compartment\_id | OCID of the compartment that holds the cluster and its network. | `string` | n/a | yes |
| kubernetes\_version | Kubernetes version of the control plane and the node pool, as OKE names it (for example `v1.34.1`). | `string` | n/a | yes |
| name | Name of the cluster; every other resource's display name starts with it (for example `example-lab`). | `string` | n/a | yes |
| node\_pool | The node pool: its shape, the number of nodes, each node's OCPUs and memory, the OCID of its node image, and an optional boot volume size. | ```object({ shape = string count = number ocpus = number memory_in_gbs = number image_id = string boot_volume_size_in_gbs = optional(number) })``` | n/a | yes |
| deletion\_protection | Protect the cluster from deletion: blocks `tofu destroy` of this component. Set false only for disposable clusters. | `bool` | `true` | no |
| load\_balancer\_allowed\_cidrs | CIDR blocks that may reach the public load balancer on ports 80 and 443. | `list(string)` | ```[ "0.0.0.0/0" ]``` | no |
| pods\_cidr | CIDR block of the pods' flannel overlay network. | `string` | `"10.244.0.0/16"` | no |
| services\_cidr | CIDR block of the Kubernetes services. | `string` | `"10.96.0.0/16"` | no |
| tags | OCI freeform tags applied to every resource. | `map(string)` | `{}` | no |
| vcn\_cidr | CIDR block of the VCN, a /16; the API endpoint, bastion, node and load balancer subnets are carved from it. | `string` | `"10.0.0.0/16"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| api\_private\_endpoint | Private address and port of the Kubernetes API endpoint, which a bastion session forwards to. |
| bastion\_id | OCID of the OCI Bastion that reaches the API endpoint. |
| cluster\_id | OCID of the cluster. |
| kubernetes\_cluster\_ca\_certificate | PEM of the CA that signs the API endpoint's certificate. |
| load\_balancer\_subnet\_cidr | CIDR block of the public subnet where the cluster's load balancers are created. |
| pods\_cidr | CIDR block of the pods' overlay network. |
| vcn\_id | OCID of the cluster's VCN. |
<!-- prettier-ignore-end -->
<!-- END_TF_DOCS -->
