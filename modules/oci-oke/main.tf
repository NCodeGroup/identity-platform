locals {
  tags = merge(var.tags, {
    component           = "oci-oke"
    role                = "kubernetes"
    data_classification = "internal"
    deletion_protection = tostring(var.deletion_protection)
  })

  api_cidr     = cidrsubnet(var.vcn_cidr, 12, 0)
  bastion_cidr = cidrsubnet(var.vcn_cidr, 12, 1)
  nodes_cidr   = cidrsubnet(var.vcn_cidr, 8, 1)
  lb_cidr      = cidrsubnet(var.vcn_cidr, 8, 2)

  oci_services = data.oci_core_services.all.services[0]

  # The API endpoint admits only the workers and the bastion's subnet (ADR-1559).
  api_rules = {
    workers_api      = { direction = "INGRESS", protocol = "6", peer = local.nodes_cidr, peer_type = "CIDR_BLOCK", port = 6443 }
    workers_control  = { direction = "INGRESS", protocol = "6", peer = local.nodes_cidr, peer_type = "CIDR_BLOCK", port = 12250 }
    workers_path_mtu = { direction = "INGRESS", protocol = "1", peer = local.nodes_cidr, peer_type = "CIDR_BLOCK", port = null }
    bastion_api      = { direction = "INGRESS", protocol = "6", peer = local.bastion_cidr, peer_type = "CIDR_BLOCK", port = 6443 }
    to_services      = { direction = "EGRESS", protocol = "6", peer = local.oci_services.cidr_block, peer_type = "SERVICE_CIDR_BLOCK", port = null }
    to_workers       = { direction = "EGRESS", protocol = "6", peer = local.nodes_cidr, peer_type = "CIDR_BLOCK", port = null }
    to_workers_mtu   = { direction = "EGRESS", protocol = "1", peer = local.nodes_cidr, peer_type = "CIDR_BLOCK", port = null }
    to_services_icmp = { direction = "EGRESS", protocol = "1", peer = local.oci_services.cidr_block, peer_type = "SERVICE_CIDR_BLOCK", port = null }
  }

  kubeconfig = yamldecode(data.oci_containerengine_cluster_kube_config.this.content)
}

data "oci_core_services" "all" {
  filter {
    name   = "name"
    values = ["All .* Services In Oracle Services Network"]
    regex  = true
  }
}

resource "oci_core_vcn" "this" {
  compartment_id = var.compartment_id
  cidr_blocks    = [var.vcn_cidr]
  display_name   = "${var.name}-vcn"
  dns_label      = "oke"
  freeform_tags  = local.tags
}

# The VCN's default security list admits SSH from anywhere; every subnet has a list of its own, so the default is emptied.
resource "oci_core_default_security_list" "this" {
  manage_default_resource_id = oci_core_vcn.this.default_security_list_id
  display_name               = "${var.name}-default"
  freeform_tags              = local.tags
}

resource "oci_core_internet_gateway" "this" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-igw"
  enabled        = true
  freeform_tags  = local.tags
}

resource "oci_core_nat_gateway" "this" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-nat"
  freeform_tags  = local.tags
}

resource "oci_core_service_gateway" "this" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-sgw"
  freeform_tags  = local.tags

  services {
    service_id = local.oci_services.id
  }
}

resource "oci_core_route_table" "public" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-public"
  freeform_tags  = local.tags

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.this.id
  }
}

resource "oci_core_route_table" "private" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-private"
  freeform_tags  = local.tags

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_nat_gateway.this.id
  }

  route_rules {
    destination       = local.oci_services.cidr_block
    destination_type  = "SERVICE_CIDR_BLOCK"
    network_entity_id = oci_core_service_gateway.this.id
  }
}

resource "oci_core_network_security_group" "api" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-api"
  freeform_tags  = local.tags
}

resource "oci_core_network_security_group_security_rule" "api" {
  for_each = local.api_rules

  network_security_group_id = oci_core_network_security_group.api.id
  description               = each.key
  direction                 = each.value.direction
  protocol                  = each.value.protocol
  stateless                 = false
  source                    = each.value.direction == "INGRESS" ? each.value.peer : null
  source_type               = each.value.direction == "INGRESS" ? each.value.peer_type : null
  destination               = each.value.direction == "EGRESS" ? each.value.peer : null
  destination_type          = each.value.direction == "EGRESS" ? each.value.peer_type : null

  dynamic "tcp_options" {
    for_each = each.value.port == null ? [] : [each.value.port]

    content {
      destination_port_range {
        min = tcp_options.value
        max = tcp_options.value
      }
    }
  }

  dynamic "icmp_options" {
    for_each = each.value.protocol == "1" ? [1] : []

    content {
      type = 3
      code = 4
    }
  }
}

resource "oci_core_security_list" "api" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-api"
  freeform_tags  = local.tags
}

resource "oci_core_security_list" "bastion" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-bastion"
  freeform_tags  = local.tags

  egress_security_rules {
    destination = local.api_cidr
    protocol    = "6"
    stateless   = false

    tcp_options {
      min = 6443
      max = 6443
    }
  }
}

resource "oci_core_security_list" "nodes" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-nodes"
  freeform_tags  = local.tags

  # Flannel carries pod-to-pod traffic between the workers.
  ingress_security_rules {
    source    = local.nodes_cidr
    protocol  = "all"
    stateless = false
  }

  ingress_security_rules {
    source    = local.api_cidr
    protocol  = "6"
    stateless = false
  }

  ingress_security_rules {
    source    = "0.0.0.0/0"
    protocol  = "1"
    stateless = false

    icmp_options {
      type = 3
      code = 4
    }
  }

  ingress_security_rules {
    source    = local.lb_cidr
    protocol  = "6"
    stateless = false

    tcp_options {
      min = 30000
      max = 32767
    }
  }

  ingress_security_rules {
    source    = local.lb_cidr
    protocol  = "6"
    stateless = false

    tcp_options {
      min = 10256
      max = 10256
    }
  }

  egress_security_rules {
    destination = local.nodes_cidr
    protocol    = "all"
    stateless   = false
  }

  egress_security_rules {
    destination = local.api_cidr
    protocol    = "6"
    stateless   = false

    tcp_options {
      min = 6443
      max = 6443
    }
  }

  egress_security_rules {
    destination = local.api_cidr
    protocol    = "6"
    stateless   = false

    tcp_options {
      min = 12250
      max = 12250
    }
  }

  egress_security_rules {
    destination      = local.oci_services.cidr_block
    destination_type = "SERVICE_CIDR_BLOCK"
    protocol         = "6"
    stateless        = false
  }

  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "1"
    stateless   = false

    icmp_options {
      type = 3
      code = 4
    }
  }

  # Images, certificates and AWS are reached through the NAT gateway.
  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "6"
    stateless   = false
  }
}

resource "oci_core_security_list" "load_balancers" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "${var.name}-load-balancers"
  freeform_tags  = local.tags

  dynamic "ingress_security_rules" {
    for_each = { for pair in setproduct(var.load_balancer_allowed_cidrs, [80, 443]) : "${pair[0]}:${pair[1]}" => pair }

    content {
      source    = ingress_security_rules.value[0]
      protocol  = "6"
      stateless = false

      tcp_options {
        min = ingress_security_rules.value[1]
        max = ingress_security_rules.value[1]
      }
    }
  }

  egress_security_rules {
    destination = local.nodes_cidr
    protocol    = "6"
    stateless   = false

    tcp_options {
      min = 30000
      max = 32767
    }
  }

  egress_security_rules {
    destination = local.nodes_cidr
    protocol    = "6"
    stateless   = false

    tcp_options {
      min = 10256
      max = 10256
    }
  }
}

resource "oci_core_subnet" "api" {
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this.id
  cidr_block                 = local.api_cidr
  display_name               = "${var.name}-api"
  dns_label                  = "api"
  prohibit_public_ip_on_vnic = true
  route_table_id             = oci_core_route_table.private.id
  security_list_ids          = [oci_core_security_list.api.id]
  freeform_tags              = local.tags
}

resource "oci_core_subnet" "bastion" {
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this.id
  cidr_block                 = local.bastion_cidr
  display_name               = "${var.name}-bastion"
  dns_label                  = "bastion"
  prohibit_public_ip_on_vnic = true
  route_table_id             = oci_core_route_table.private.id
  security_list_ids          = [oci_core_security_list.bastion.id]
  freeform_tags              = local.tags
}

resource "oci_core_subnet" "nodes" {
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this.id
  cidr_block                 = local.nodes_cidr
  display_name               = "${var.name}-nodes"
  dns_label                  = "nodes"
  prohibit_public_ip_on_vnic = true
  route_table_id             = oci_core_route_table.private.id
  security_list_ids          = [oci_core_security_list.nodes.id]
  freeform_tags              = local.tags
}

resource "oci_core_subnet" "load_balancers" {
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this.id
  cidr_block                 = local.lb_cidr
  display_name               = "${var.name}-load-balancers"
  dns_label                  = "lb"
  prohibit_public_ip_on_vnic = false
  route_table_id             = oci_core_route_table.public.id
  security_list_ids          = [oci_core_security_list.load_balancers.id]
  freeform_tags              = local.tags
}

# A Basic cluster has no control-plane charge; an Enhanced cluster's control plane is charged (ADR-1521).
resource "oci_containerengine_cluster" "this" {
  compartment_id     = var.compartment_id
  name               = var.name
  kubernetes_version = var.kubernetes_version
  vcn_id             = oci_core_vcn.this.id
  type               = "BASIC_CLUSTER"
  freeform_tags      = local.tags

  cluster_pod_network_options {
    cni_type = "FLANNEL_OVERLAY"
  }

  endpoint_config {
    is_public_ip_enabled = false
    subnet_id            = oci_core_subnet.api.id
    nsg_ids              = [oci_core_network_security_group.api.id]
  }

  options {
    service_lb_subnet_ids = [oci_core_subnet.load_balancers.id]

    kubernetes_network_config {
      pods_cidr     = var.pods_cidr
      services_cidr = var.services_cidr
    }

    persistent_volume_config {
      freeform_tags = local.tags
    }

    service_lb_config {
      freeform_tags = local.tags
    }
  }
}

# prevent_destroy can't take a variable, so a conditional guard blocks `tofu destroy` of the component while protected.
resource "terraform_data" "deletion_guard" {
  count = var.deletion_protection ? 1 : 0

  input = oci_containerengine_cluster.this.id

  lifecycle {
    prevent_destroy = true
  }
}

resource "oci_containerengine_node_pool" "this" {
  compartment_id     = var.compartment_id
  cluster_id         = oci_containerengine_cluster.this.id
  name               = "${var.name}-nodes"
  kubernetes_version = var.kubernetes_version
  node_shape         = var.node_pool.shape
  freeform_tags      = local.tags

  node_shape_config {
    ocpus         = var.node_pool.ocpus
    memory_in_gbs = var.node_pool.memory_in_gbs
  }

  node_source_details {
    source_type             = "IMAGE"
    image_id                = var.node_pool.image_id
    boot_volume_size_in_gbs = var.node_pool.boot_volume_size_in_gbs == null ? null : tostring(var.node_pool.boot_volume_size_in_gbs)
  }

  node_config_details {
    size          = var.node_pool.count
    freeform_tags = local.tags

    dynamic "placement_configs" {
      for_each = var.availability_domains

      content {
        availability_domain = placement_configs.value
        subnet_id           = oci_core_subnet.nodes.id
      }
    }

    node_pool_pod_network_option_details {
      cni_type = "FLANNEL_OVERLAY"
    }
  }
}

# The bastion lets a run reach the private API endpoint through a port-forwarding session of its own (ADR-1559).
resource "oci_bastion_bastion" "this" {
  compartment_id               = var.compartment_id
  bastion_type                 = "STANDARD"
  name                         = replace(var.name, "-", "")
  target_subnet_id             = oci_core_subnet.bastion.id
  client_cidr_block_allow_list = var.api_client_cidrs
  max_session_ttl_in_seconds   = 1800
  freeform_tags                = local.tags
}

data "oci_containerengine_cluster_kube_config" "this" {
  cluster_id    = oci_containerengine_cluster.this.id
  endpoint      = "PRIVATE_ENDPOINT"
  token_version = "2.0.0"
}
