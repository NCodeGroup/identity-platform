mock_provider "oci" {
  mock_data "oci_core_services" {
    defaults = {
      services = [{
        cidr_block  = "all-phx-services-in-oracle-services-network"
        description = "All PHX Services In Oracle Services Network"
        id          = "ocid1.service.oc1.phx.example"
        name        = "All PHX Services In Oracle Services Network"
      }]
    }
  }

  mock_data "oci_containerengine_cluster_kube_config" {
    defaults = {
      content = <<-EOT
        apiVersion: v1
        kind: Config
        clusters:
          - name: example
            cluster:
              certificate-authority-data: Q0E=
              server: https://10.0.0.2:6443
        users: []
        contexts: []
      EOT
    }
  }
}

variables {
  name               = "example-lab"
  compartment_id     = "ocid1.compartment.oc1..example"
  kubernetes_version = "v1.34.1"
  availability_domains = [
    "Abcd:PHX-AD-1",
    "Abcd:PHX-AD-2",
  ]
  node_pool = {
    shape         = "VM.Standard.A1.Flex"
    count         = 2
    ocpus         = 1
    memory_in_gbs = 6
    image_id      = "ocid1.image.oc1.phx.example"
  }
  api_client_cidrs = ["0.0.0.0/0"]
  tags = {
    environment = "lab"
  }
}

run "cluster_is_basic_with_flannel" {
  command = plan

  assert {
    condition     = oci_containerengine_cluster.this.type == "BASIC_CLUSTER"
    error_message = "The cluster must be a Basic cluster, which has no control-plane charge."
  }

  assert {
    condition     = oci_containerengine_cluster.this.cluster_pod_network_options[0].cni_type == "FLANNEL_OVERLAY" && oci_containerengine_node_pool.this.node_config_details[0].node_pool_pod_network_option_details[0].cni_type == "FLANNEL_OVERLAY"
    error_message = "The cluster and its nodes must use the flannel overlay."
  }
}

run "api_endpoint_is_private" {
  command = plan

  assert {
    condition     = !oci_containerengine_cluster.this.endpoint_config[0].is_public_ip_enabled
    error_message = "The API endpoint must have no public IP (ADR-1559)."
  }

  assert {
    condition = toset([
      for r in values(oci_core_network_security_group_security_rule.api) : r.source
      if r.direction == "INGRESS" && try(r.tcp_options[0].destination_port_range[0].min, 0) == 6443
    ]) == toset(["10.0.1.0/24", "10.0.0.16/28"])
    error_message = "Only the workers and the bastion's subnet may reach the API on 6443."
  }
}

run "bastion_admits_the_listed_clients" {
  command = plan

  variables {
    api_client_cidrs = ["192.0.2.0/24"]
  }

  assert {
    condition     = oci_bastion_bastion.this.client_cidr_block_allow_list == tolist(["192.0.2.0/24"]) && oci_bastion_bastion.this.bastion_type == "STANDARD"
    error_message = "The bastion must admit exactly api_client_cidrs."
  }

  assert {
    condition     = oci_bastion_bastion.this.max_session_ttl_in_seconds == 1800
    error_message = "A bastion session must live at most 30 minutes (ADR-1559)."
  }
}

run "nodes_spread_over_each_availability_domain" {
  command = plan

  assert {
    condition     = length(oci_containerengine_node_pool.this.node_config_details[0].placement_configs) == 2 && oci_containerengine_node_pool.this.node_config_details[0].size == 2
    error_message = "The node pool must place its nodes in every listed availability domain."
  }

  assert {
    condition     = oci_containerengine_node_pool.this.node_shape_config[0].ocpus == 1 && oci_containerengine_node_pool.this.node_shape_config[0].memory_in_gbs == 6
    error_message = "Each node must get the node_pool's OCPUs and memory."
  }
}

run "workers_get_no_public_ip" {
  command = plan

  assert {
    condition     = oci_core_subnet.nodes.prohibit_public_ip_on_vnic && oci_core_subnet.api.prohibit_public_ip_on_vnic && oci_core_subnet.bastion.prohibit_public_ip_on_vnic
    error_message = "Workers, the API endpoint and the bastion must have no public address."
  }

  assert {
    condition     = !oci_core_subnet.load_balancers.prohibit_public_ip_on_vnic
    error_message = "Only the load balancer subnet may hold public addresses."
  }
}

run "default_security_list_is_emptied" {
  command = plan

  assert {
    condition     = length(oci_core_default_security_list.this.ingress_security_rules) == 0 && length(oci_core_default_security_list.this.egress_security_rules) == 0
    error_message = "The VCN's default security list must admit nothing."
  }
}

run "subnets_are_carved_from_the_vcn" {
  command = plan

  assert {
    condition     = output.load_balancer_subnet_cidr == "10.0.2.0/24" && oci_core_subnet.api.cidr_block == "10.0.0.0/28" && oci_core_subnet.nodes.cidr_block == "10.0.1.0/24"
    error_message = "The subnets must be carved from vcn_cidr."
  }
}

run "load_balancers_admit_only_web_ports" {
  command = plan

  variables {
    load_balancer_allowed_cidrs = ["198.51.100.0/24"]
  }

  assert {
    condition     = toset([for r in oci_core_security_list.load_balancers.ingress_security_rules : "${r.source}:${r.tcp_options[0].min}"]) == toset(["198.51.100.0/24:80", "198.51.100.0/24:443"])
    error_message = "The load balancers must admit only ports 80 and 443 from load_balancer_allowed_cidrs."
  }
}

run "tags_merge_component_keys" {
  command = plan

  assert {
    condition = (
      oci_core_vcn.this.freeform_tags["environment"] == "lab" &&
      oci_core_vcn.this.freeform_tags["component"] == "oci-oke" &&
      oci_containerengine_cluster.this.freeform_tags["deletion_protection"] == "true"
    )
    error_message = "Component tags must merge over the caller's tags."
  }
}

run "protection_follows_variable" {
  command = plan

  variables {
    deletion_protection = false
  }

  assert {
    condition     = length(terraform_data.deletion_guard) == 0
    error_message = "Disposable clusters must be destroyable."
  }
}

run "rejects_bad_image" {
  command = plan

  variables {
    node_pool = {
      shape         = "VM.Standard.A1.Flex"
      count         = 2
      ocpus         = 1
      memory_in_gbs = 6
      image_id      = "ami-123"
    }
  }

  expect_failures = [var.node_pool]
}

run "rejects_non_16_vcn" {
  command = plan

  variables {
    vcn_cidr = "10.0.0.0/20"
  }

  expect_failures = [var.vcn_cidr]
}

run "rejects_no_api_clients" {
  command = plan

  variables {
    api_client_cidrs = []
  }

  expect_failures = [var.api_client_cidrs]
}

run "rejects_bad_kubernetes_version" {
  command = plan

  variables {
    kubernetes_version = "1.34"
  }

  expect_failures = [var.kubernetes_version]
}

run "rejects_an_uppercase_name" {
  command = plan

  variables {
    name = "Example-Lab"
  }

  expect_failures = [var.name]
}

run "rejects_a_compartment_id_that_is_not_a_compartment" {
  command = plan

  variables {
    compartment_id = "ocid1.vcn.oc1..example"
  }

  expect_failures = [var.compartment_id]
}

run "rejects_no_availability_domain" {
  command = plan

  variables {
    availability_domains = []
  }

  expect_failures = [var.availability_domains]
}

run "rejects_four_availability_domains" {
  command = plan

  variables {
    availability_domains = ["Abcd:PHX-AD-1", "Abcd:PHX-AD-2", "Abcd:PHX-AD-3", "Abcd:PHX-AD-4"]
  }

  expect_failures = [var.availability_domains]
}

run "rejects_a_load_balancer_source_that_is_not_a_cidr" {
  command = plan

  variables {
    load_balancer_allowed_cidrs = ["anywhere"]
  }

  expect_failures = [var.load_balancer_allowed_cidrs]
}

run "rejects_a_pods_cidr_without_a_prefix_length" {
  command = plan

  variables {
    pods_cidr = "10.244.0.0"
  }

  expect_failures = [var.pods_cidr]
}

run "rejects_a_services_cidr_without_a_prefix_length" {
  command = plan

  variables {
    services_cidr = "10.96.0.0"
  }

  expect_failures = [var.services_cidr]
}
